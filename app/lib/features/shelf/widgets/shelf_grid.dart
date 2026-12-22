import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yun_audiobook/app/providers.dart';
import 'package:yun_audiobook/app/routes.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/features/common/error_text.dart';
import 'package:yun_audiobook/features/common/widgets/series_cover.dart';
import 'package:yun_audiobook/l10n/l10n.dart';

/// 书架的封面网格（library-catalog 规格「书架管理」）。常见手机三列，平板更多。
class ShelfGrid extends StatelessWidget {
  const ShelfGrid({
    required this.shelf,
    required this.selecting,
    required this.selected,
    required this.onToggle,
    required this.onLongPress,
    super.key,
  });

  final List<Series> shelf;
  final bool selecting;
  final Set<String> selected;
  final void Function(String id) onToggle;
  final void Function(String id) onLongPress;

  static const _gap = 18.0;
  static const _side = 20.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final room = box.maxWidth - _side * 2;
          final columns = ((room + _gap) / (120 + _gap)).ceil().clamp(3, 8);
          final width = (room - _gap * (columns - 1)) / columns;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(_side, 12, _side, 28),
            // 书少到不满一屏时也要能下拉刷新
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: _gap,
              mainAxisSpacing: 20,
              // 封面高度随列宽，文字高度随系统字号，两部分分开算才不会溢出
              mainAxisExtent: width / jacketAspectRatio +
                  ShelfTile.textExtent(MediaQuery.textScalerOf(context)),
            ),
            itemCount: shelf.length,
            itemBuilder: (context, i) {
              final series = shelf[i];
              return ShelfTile(
                key: ValueKey(series.id),
                series: series,
                width: width,
                selecting: selecting,
                selected: selected.contains(series.id),
                onToggle: () => onToggle(series.id),
                onLongPress: () => onLongPress(series.id),
              );
            },
          );
        },
      );
}

/// 书架上的一本：封面、进度线、书名、状态。
class ShelfTile extends ConsumerWidget {
  const ShelfTile({
    required this.series,
    required this.width,
    super.key,
    this.selecting = false,
    this.selected = false,
    this.onToggle,
    this.onLongPress,
  });

  final Series series;
  final double width;

  /// 书架管理模式：点封面切换选中，不进详情。
  final bool selecting;
  final bool selected;
  final VoidCallback? onToggle;

  /// 长按进入管理模式并选中这一本。
  final VoidCallback? onLongPress;

  static const _titleSize = 13.0;
  static const _statusSize = 11.0;
  static const _titleLine = 1.35;
  static const _statusLine = 1.4;

  /// 封面以下的高度：进度线、两行书名、一行状态。
  static double textExtent(TextScaler scaler) =>
      8 +
      3 +
      6 +
      // 每行文字实际占的高度会取整到像素，按整数进位才不会差半个像素溢出
      (scaler.scale(_titleSize) * _titleLine).ceilToDouble() * 2 +
      3 +
      (scaler.scale(_statusSize) * _statusLine).ceilToDouble() +
      1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l = context.l10n;
    // 正在播的这本按播放器的实时条目显示：库里的进度每 5 秒才写一次，
    // 自动续到下一章后书架还停在上一章，和底下的播放条对不上。
    // 只取序号，免得位置每 200ms 一跳就把整架书重建一遍
    final liveIndex = ref.watch(
      playbackProvider.select((a) {
        final snap = a.value;
        return snap?.series?.id == series.id ? snap!.index : null;
      }),
    );
    final notStarted = liveIndex == null &&
        series.lastPlayedAt == null &&
        series.currentEpisodeIndex == 0 &&
        series.currentPositionMs == 0;
    final progress = ref.watch(
          shelfProgressProvider.select((a) => a.value?[series.id]),
        ) ??
        series.progress;

    return InkWell(
      onTap: selecting
          ? onToggle
          : () => unawaited(context.push(Routes.series(series.id))),
      onLongPress: selecting ? null : onLongPress,
      borderRadius: BorderRadius.circular(6),
      child: Semantics(
        selected: selecting ? selected : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cover(scheme, playing: liveIndex != null),
            const SizedBox(height: 8),
            // 没听过的书不画空轨道；位置照留，同一排的书名才对得齐
            SizedBox(
              height: 3,
              child: notStarted || series.episodeCount == 0
                  ? null
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              series.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: _titleSize,
                height: _titleLine,
                letterSpacing: 0,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _status(l, liveIndex, notStarted: notStarted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: _statusSize,
                height: _statusLine,
                letterSpacing: 0,
                color: series.sourceMissing
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(ColorScheme scheme, {required bool playing}) {
    final height = width / jacketAspectRatio;
    return Stack(
      children: [
        Opacity(
          // 源文件没了的书始终是灰下去的
          opacity: series.sourceMissing ? 0.45 : 1,
          child: SeriesCover(
            title: series.title,
            coverFsId: series.coverFsId,
            localPath: series.coverLocalPath,
            width: width,
            height: height,
          ),
        ),
        if (selecting && selected)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: scheme.primary, width: 3),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        // 标记放左下角：竖排书名从右上角起，不会被盖住
        if (selecting)
          Positioned(
            left: 8,
            bottom: 8,
            child: _Badge(
              icon: selected ? Icons.check : null,
              background: selected ? scheme.primary : scheme.surface,
              foreground: scheme.onPrimary,
              border: selected ? scheme.surface : scheme.outline,
            ),
          )
        else if (playing)
          Positioned(
            left: 8,
            bottom: 8,
            child: _Badge(
              icon: Icons.graphic_eq,
              background: scheme.primary,
              foreground: scheme.onPrimary,
              border: scheme.surface,
            ),
          ),
      ],
    );
  }

  /// 网盘路径消失时保留条目与进度，只做提示（规格要求）。
  String _status(
    AppLocalizations l,
    int? liveIndex, {
    required bool notStarted,
  }) {
    final unit = l.unit(series.kind);
    if (series.sourceMissing) return l.shelfSourceMissing;
    // 刚同步回来的书章节还没解析，说「共 0 章」是自相矛盾的
    if (series.episodeCount == 0) return l.shelfPendingEpisodes;
    if (series.finished && liveIndex == null) return l.shelfFinished;
    if (notStarted) return l.shelfNotStarted(series.episodeCount, unit);
    return l.episodeOfTotal(
      (liveIndex ?? series.currentEpisodeIndex) + 1,
      series.episodeCount,
      unit,
    );
  }
}

/// 压在封面上的圆形标记。实底加描边，什么颜色的封面上都看得清。
class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final IconData? icon;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 1.5),
        ),
        child: icon == null ? null : Icon(icon, size: 16, color: foreground),
      );
}
