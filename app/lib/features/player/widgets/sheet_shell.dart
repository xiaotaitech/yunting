import 'package:flutter/material.dart';

/// 底部选择弹窗的外壳。
///
/// 正常字号下选项一屏排完；小屏配大字号仍可能放不下，所以限高并可滚动，
/// 不会有选项被切掉点不到。
class SheetShell extends StatelessWidget {
  const SheetShell({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        // 最多占屏幕七成，剩下的留给背景，让人知道点空白能关掉
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetTitle(title),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 弹窗标题，左对齐，与下面的内容同一条左缘。
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

/// 三列等宽的选项格子。
class ChoiceGrid extends StatelessWidget {
  const ChoiceGrid({required this.children, super.key});

  static const gap = 10.0;
  static const _columns = 3;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        spacing: gap,
        children: [
          for (var i = 0; i < children.length; i += _columns)
            Row(
              spacing: gap,
              children: [
                for (var j = i; j < i + _columns; j++)
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      );
}

/// 弹窗里的一个选项，当前项反色。
class SheetChoice extends StatelessWidget {
  const SheetChoice({
    required this.label,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: selected ? scheme.onPrimary : scheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
