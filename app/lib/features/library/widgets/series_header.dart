import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/domain/local_media.dart';
import 'package:yun_audiobook/features/common/error_text.dart';
import 'package:yun_audiobook/features/common/format.dart';
import 'package:yun_audiobook/features/common/widgets/series_cover.dart';
import 'package:yun_audiobook/features/shelf/widgets/resume_action.dart';
import 'package:yun_audiobook/l10n/l10n.dart';

/// 详情页头部：封面、书名、概况，和一个从断点接着听的主按钮。
class SeriesHeader extends ConsumerWidget {
  const SeriesHeader({required this.series, required this.episodes, super.key});

  final Series series;
  final List<Episode> episodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final unit = l.unit(series.kind);
    final cached = episodes.where((e) => e.isCached).length;
    final total = episodes.fold<int>(0, (a, e) => a + e.size);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SeriesCover(
            title: series.title,
            coverFsId: series.coverFsId,
            localPath: series.coverLocalPath,
            width: 114,
            height: 152,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 152),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        series.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style:
                            theme.textTheme.titleLarge?.copyWith(fontSize: 20),
                      ),
                      if (series.author != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            series.author!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        l.detailSummary(
                          episodes.length,
                          unit,
                          formatBytes(total),
                        ),
                        style: muted,
                      ),
                      // 一章都没离线时不说「已离线 0 / 9 章」；
                      // 本机书与课程视频没有离线这回事，cached 恒为 0
                      if (cached > 0 && !series.isLocal)
                        Text(
                          l.detailOfflineCount(cached, episodes.length, unit),
                          style: muted,
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: series.sourceMissing
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline, size: 18),
                              const SizedBox(width: 6),
                              Expanded(child: Text(l.detailSourceMissing)),
                            ],
                          )
                        : FilledButton.icon(
                            onPressed: episodes.isEmpty
                                ? null
                                : () => unawaited(
                                      resumeSeries(context, ref, series),
                                    ),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              series.finished
                                  ? l.detailRestart
                                  : series.notStarted
                                      ? l.detailStart
                                      : l.detailContinue,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
