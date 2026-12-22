import 'package:flutter/material.dart';

/// 章节列表行首的序号，详情页与播放页的章节面板共用。当前章加粗、用墨色。
class EpisodeNumber extends StatelessWidget {
  const EpisodeNumber({
    required this.number,
    required this.isCurrent,
    super.key,
  });

  final int number;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 28,
      child: Text(
        '$number',
        maxLines: 1,
        style: TextStyle(
          fontSize: 15,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
          color: isCurrent ? scheme.primary : scheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
