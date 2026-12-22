/// 全书剩余时间的估算（cover-led-redesign D6）。纯函数。
library;

import 'package:yun_audiobook/domain/entities.dart';

/// 从 [index] 章的 [position] 听到全书结束还要多久，按 [speed] 折算。
///
/// 章节时长要播放器加载过才知道，文件大小认领时就有。同一本书的码率通常一致，
/// 所以用已知章节的「时长 / 大小」去估未知的。一章时长都不知道时返回 null——
/// 宁可不显示，也不编一个数字。
Duration? remainingInSeries(
  List<Episode> episodes, {
  required int index,
  required Duration position,
  double speed = 1,
}) {
  if (index < 0 || index >= episodes.length || speed <= 0) return null;
  var knownMs = 0;
  var knownSize = 0;
  for (final e in episodes) {
    final ms = e.durationMs;
    if (ms == null || ms <= 0 || e.size <= 0) continue;
    knownMs += ms;
    knownSize += e.size;
  }
  if (knownSize == 0) return null;
  final msPerByte = knownMs / knownSize;
  double lengthOf(Episode e) => e.durationMs?.toDouble() ?? e.size * msPerByte;

  final current = lengthOf(episodes[index]) - position.inMilliseconds;
  var left = current < 0 ? 0.0 : current;
  for (final e in episodes.skip(index + 1)) {
    left += lengthOf(e);
  }
  return Duration(milliseconds: (left / speed).round());
}
