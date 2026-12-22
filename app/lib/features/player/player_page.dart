import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:yun_audiobook/app/providers.dart';
import 'package:yun_audiobook/app/routes.dart';
import 'package:yun_audiobook/core/errors.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/domain/listening_progress.dart';
import 'package:yun_audiobook/features/common/error_text.dart';
import 'package:yun_audiobook/features/common/format.dart';
import 'package:yun_audiobook/features/common/widgets/book_theme.dart';
import 'package:yun_audiobook/features/common/widgets/series_cover.dart';
import 'package:yun_audiobook/features/library/library_controller.dart';
import 'package:yun_audiobook/features/player/widgets/mini_player.dart';
import 'package:yun_audiobook/features/player/widgets/player_actions.dart';
import 'package:yun_audiobook/features/player/widgets/position_bar.dart';
import 'package:yun_audiobook/features/player/widgets/transport_controls.dart';
import 'package:yun_audiobook/features/player/widgets/video_surface.dart';
import 'package:yun_audiobook/l10n/l10n.dart';
import 'package:yun_audiobook/playback/playback_session.dart';

/// 播放页（audio-playback 规格）。
class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key});

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  // 原来这两个订阅从不取消：每进一次播放页就多挂一个监听，页面关掉后还在
  StreamSubscription<PlaybackHint>? _hintSub;
  StreamSubscription<PlaybackFailure>? _failureSub;

  @override
  void dispose() {
    unawaited(_hintSub?.cancel());
    unawaited(_failureSub?.cancel());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final session = ref.read(playbackSessionProvider);

    // 反复缓冲时提示改用离线下载，并直接给出一键下载入口
    // （规格「速率不足提示」）
    _hintSub = session.hints.listen((hint) {
      if (!mounted) return;
      final l = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.playbackHint(hint)),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l.playerDownloadSeries,
            onPressed: _downloadCurrent,
          ),
        ),
      );
    });

    // 恢复失败达到上限时给出可重试的提示（规格「连续失败后报错」）
    _failureSub = session.failures.listen((f) {
      if (!mounted) return;
      final l = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.playbackFailure(f)),
          action: f.canRetry
              ? SnackBarAction(
                  label: l.actionRetry,
                  onPressed: () => unawaited(session.retry()),
                )
              // 网盘没登录或授权失效：给个登录入口（本地优先，退出后不会自动跳登录页）
              : f.kind == DriveErrorKind.authExpired ||
                      f.kind == DriveErrorKind.authInvalid
                  ? SnackBarAction(
                      label: l.actionSignIn,
                      onPressed: () => unawaited(context.push(Routes.login)),
                    )
                  : null,
          duration: const Duration(seconds: 6),
        ),
      );
    });
  }

  Future<void> _downloadCurrent() async {
    final snap = ref.read(playbackSessionProvider).current;
    final series = snap.series;
    if (series == null) return;
    // 先取 messenger 与文案，避免跨 await 后再碰 context
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    await ref.read(libraryControllerProvider.notifier).downloadAll(series);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          l.playerDownloadQueued(snap.episodes.length, l.unit(series.kind)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 用快照流驱动，换章时页面会自己刷新；
    // 自动续播后标题不会停在上一章。只取标题相关字段，
    // 避免 200ms 一次的位置更新重建整页。
    final (series, episode, index, count) = ref.watch(
      playbackProvider.select((a) {
        final s = a.value;
        return (s?.series, s?.episode, s?.index ?? 0, s?.episodes.length ?? 0);
      }),
    );

    if (series == null || episode == null) {
      return Scaffold(
        body: Center(child: Text(context.l10n.playerNothingPlaying)),
      );
    }
    return BookTheme(
      series: series,
      child: _PlayerBody(
        series: series,
        episode: episode,
        index: index,
        count: count,
      ),
    );
  }
}

class _PlayerBody extends StatelessWidget {
  const _PlayerBody({
    required this.series,
    required this.episode,
    required this.index,
    required this.count,
  });

  final Series series;
  final Episode episode;
  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final small = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        // 整页是从底部升上来的，收起用向下的箭头
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(Icons.keyboard_arrow_down, size: 30),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  // 课程条目显示画面（可全屏）；有声书显示封面
                  child: episode.mediaKind == MediaKind.video
                      ? const VideoSurface()
                      : _PlayerCover(series: series),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                episode.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      series.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                  const SizedBox(width: 16),
                  _SeriesLeft(kind: series.kind, style: muted),
                ],
              ),
              const SizedBox(height: 16),
              PositionBar(
                center: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.episodeOfTotal(index + 1, count, l.unit(series.kind)),
                      style: small,
                    ),
                    // 「已离线」是「这章断网也能听」的承诺，值得一个标识
                    if (episode.isCached) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.offline_pin,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 3),
                      Text(l.playerOffline, style: small),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const TransportControls(),
              const SizedBox(height: 16),
              PlayerActions(kind: series.kind),
            ],
          ),
        ),
      ),
    );
  }
}

/// 放大的封面：按原图比例放到最大，不裁切；没有封面的书是整张书封。
class _PlayerCover extends ConsumerWidget {
  const _PlayerCover({required this.series});

  final Series series;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref
        .watch(
          coverLookProvider(
            title: series.title,
            fsId: series.coverFsId,
            localPath: series.coverLocalPath,
          ),
        )
        .value;
    // 个别封面是极端的长条，限一下免得缩成一根
    final ratio = (look?.aspectRatio ?? jacketAspectRatio).clamp(0.6, 1.6);
    return LayoutBuilder(
      builder: (context, box) {
        final width = [
          box.maxWidth,
          box.maxHeight * ratio,
          // 平板与横屏上不无限放大
          360.0 * (ratio < 1 ? ratio * 1.2 : 1),
        ].reduce(math.min);
        final cover = SeriesCover(
          title: series.title,
          coverFsId: series.coverFsId,
          localPath: series.coverLocalPath,
          width: width,
          height: width / ratio,
          radius: 8,
        );
        return Hero(
          tag: nowPlayingCoverTag,
          // 播放条上的小封面只印首字。飞行途中统一用大封面缩放，不会中途变样
          flightShuttleBuilder: (_, __, ___, ____, _____) =>
              FittedBox(fit: BoxFit.cover, child: cover),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x38000000),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: cover,
          ),
        );
      },
    );
  }
}

/// 全书大约还剩多久，按当前倍速。只精确到分钟，所以也只在分钟变了时重建。
class _SeriesLeft extends ConsumerWidget {
  const _SeriesLeft({required this.kind, required this.style});

  final SeriesKind kind;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final text = ref.watch(
      playbackProvider.select((a) {
        final s = a.value;
        if (s == null) return null;
        final left = remainingInSeries(
          s.episodes,
          index: s.index,
          position: s.position,
          speed: s.engine.speed,
        );
        return left == null ? null : formatLeft(l, kind, left);
      }),
    );
    return Text(
      text ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}
