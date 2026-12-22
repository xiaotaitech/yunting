import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 没有封面的书的排版书封（cover-led-redesign D4）。
///
/// 中文书名竖排、自右向左，像真的书脊与扉页；拉丁字母书名横排。配色与点缀只由
/// 书名决定，同一本书在哪里、什么时候看都一样。小于 [compactWidth] 时一整个
/// 书名印上去也读不出来，只留首字。
class CoverJacket extends StatelessWidget {
  const CoverJacket({
    required this.title,
    required this.width,
    required this.height,
    super.key,
  });

  static const compactWidth = 72.0;

  final String title;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _JacketPainter(
          title: title,
          compact: width < compactWidth,
        ),
      );
}

/// 书封的一组配色：底、字、点缀。
class JacketPalette {
  const JacketPalette(this.ground, this.ink, this.accent);

  final Color ground;
  final Color ink;
  final Color accent;

  static const all = [
    // 胭脂、黛蓝、石绿、赭石、藤黄
    JacketPalette(Color(0xFF8E2A35), Color(0xFFF7E9E1), Color(0xFFAF4149)),
    JacketPalette(Color(0xFF2B4160), Color(0xFFEAF0F5), Color(0xFF3F5D85)),
    JacketPalette(Color(0xFF2C6B57), Color(0xFFEDF5EE), Color(0xFF418871)),
    JacketPalette(Color(0xFF8A4B2A), Color(0xFFFAEDE0), Color(0xFFA96540)),
    JacketPalette(Color(0xFFE3B23C), Color(0xFF33260A), Color(0xFFD39A22)),
    // 藕荷、鸦青、竹青、朱砂、月白
    JacketPalette(Color(0xFFB79AB5), Color(0xFF2E1D30), Color(0xFFA382A1)),
    JacketPalette(Color(0xFF33414A), Color(0xFFEEF1F2), Color(0xFF4A5C67)),
    JacketPalette(Color(0xFF8FA98A), Color(0xFF1D2A1C), Color(0xFF7A9774)),
    JacketPalette(Color(0xFFB93F2A), Color(0xFFFFF4EE), Color(0xFFD05A42)),
    JacketPalette(Color(0xFFC9D8DE), Color(0xFF1C2F39), Color(0xFFB3C7CF)),
  ];

  static JacketPalette of(String title) => all[_stableHash(title) % all.length];
}

final _han = RegExp('[㐀-鿿]');

/// 书名里的停顿：在这里换列，标点本身不印。
final _breaks = RegExp(r'[\s：:，,。.、；;！!？?·—\-_（）()《》「」【】\[\]]+');

/// 竖排时每一列的字：第一段是主书名，其余并成副题。
({String main, String sub}) splitTitle(String title) {
  final parts = title.split(_breaks).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return (main: '书', sub: '');
  return (main: parts.first, sub: parts.skip(1).join());
}

/// 书名里第一个「能当字用」的字符。
///
/// 直接取 `title[0]` 不行：真实数据里有 `%90的不舒服，呼吸就能解决`
/// 这种以符号开头的标题，书封上印一个「%」毫无意义。
String initialOf(String title) {
  final match = RegExp('[A-Za-z0-9一-鿿]').firstMatch(title);
  if (match != null) return match.group(0)!.toUpperCase();
  final trimmed = title.trim();
  // runes 而不是 substring(0,1)：别把代理对（emoji 之类）切成半个字符
  return trimmed.isEmpty ? '书' : String.fromCharCode(trimmed.runes.first);
}

/// 自己实现哈希而不是用 `String.hashCode`：后者在不同进程里可以不一样，
/// 那会让同一本书今天蓝、明天绿。这个只取决于字符本身。
int _stableHash(String s) {
  var h = 2166136261;
  for (final unit in s.codeUnits) {
    h = (h ^ unit) * 16777619 & 0x7fffffff;
  }
  return h;
}

class _JacketPainter extends CustomPainter {
  _JacketPainter({required this.title, required this.compact})
      : palette = JacketPalette.of(title);

  final String title;
  final bool compact;
  final JacketPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = palette.ground);
    _paintAccent(canvas, size);
    if (compact) {
      final glyph = _glyph(initialOf(title), size.shortestSide * 0.5);
      glyph.paint(
        canvas,
        Offset(
          (size.width - glyph.width) / 2,
          (size.height - glyph.height) / 2,
        ),
      );
    } else if (_han.allMatches(title).length * 2 >= title.runes.length) {
      _paintVertical(canvas, size);
    } else {
      _paintHorizontal(canvas, size);
    }
  }

  /// 一块同色系的点缀：书脊、下沿或一轮圆，三选一。
  void _paintAccent(Canvas canvas, Size size) {
    final paint = Paint()..color = palette.accent;
    switch (_stableHash('$title/构图') % 3) {
      case 0:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width * 0.13, size.height),
          paint,
        );
      case 1:
        canvas.drawRect(
          Rect.fromLTRB(0, size.height * 0.74, size.width, size.height),
          paint,
        );
      default:
        canvas.drawCircle(
          Offset(size.width * 0.24, size.height * 0.84),
          size.width * 0.42,
          paint,
        );
    }
  }

  void _paintVertical(Canvas canvas, Size size) {
    final (:main, :sub) = splitTitle(title);
    final margin = size.width * 0.1;
    final usable = size.height - margin * 2;
    const leading = 1.1;

    // 从大到小试字号，主书名最多两列；最小号仍放不下就截断加省略号
    var font = size.width * 0.27;
    final smallest = size.width * 0.15;
    int perColumn() => math.max(1, usable ~/ (font * leading));
    while (font > smallest && main.runes.length > perColumn()) {
      font -= size.width * 0.01;
    }

    var right = size.width - margin;
    void column(List<String> chars, double fontSize, double top) {
      var y = top;
      for (final ch in chars) {
        final glyph = _glyph(ch, fontSize);
        glyph.paint(
          canvas,
          Offset(right - fontSize + (fontSize - glyph.width) / 2, y),
        );
        y += fontSize * leading;
      }
      right -= fontSize * 1.28;
    }

    for (final chars in _columns(main, perColumn(), 2)) {
      column(chars, font, margin);
    }
    if (sub.isNotEmpty) {
      final small = math.min(font * 0.62, size.width * 0.135);
      // 副题比主书名低两个字起头，主次一眼分明
      final top = margin + small * 1.6;
      final rows =
          math.max(1, (size.height - margin - top) ~/ (small * leading));
      right -= small * 0.1;
      final room = math.max(1, (right - margin) ~/ (small * 1.28));
      for (final chars in _columns(sub, rows, math.min(room, 2))) {
        column(chars, small, top);
      }
    }
  }

  /// 把 [text] 切成最多 [max] 列、每列 [rows] 字；放不下时末字换成竖排省略号。
  static List<List<String>> _columns(String text, int rows, int max) {
    final chars = text.runes.map(String.fromCharCode).toList();
    final cut = chars.length > rows * max;
    final kept = cut ? [...chars.take(rows * max - 1), '︙'] : chars;
    return [
      for (var i = 0; i < kept.length; i += rows)
        kept.sublist(i, math.min(i + rows, kept.length)),
    ];
  }

  void _paintHorizontal(Canvas canvas, Size size) {
    final margin = size.width * 0.12;
    final room = Size(size.width - margin * 2, size.height - margin * 2);
    // 最长的单词要能整个放进一行，不在词中间断开
    for (var font = size.width * 0.19;; font -= size.width * 0.01) {
      final last = font <= size.width * 0.09;
      final text = TextPainter(
        text: TextSpan(text: title.trim(), style: _style(font, height: 1.15)),
        textDirection: TextDirection.ltr,
        maxLines: math.max(1, room.height * 0.8 ~/ (font * 1.15)),
        ellipsis: '…',
      )..layout(maxWidth: room.width);
      if (!last &&
          (text.didExceedMaxLines || text.minIntrinsicWidth > room.width)) {
        continue;
      }
      text.paint(canvas, Offset(margin, margin));
      return;
    }
  }

  TextStyle _style(double size, {double height = 1}) => TextStyle(
        fontFamily: 'serif',
        fontSize: size,
        height: height,
        fontWeight: FontWeight.w600,
        color: palette.ink,
      );

  TextPainter _glyph(String ch, double size) => TextPainter(
        text: TextSpan(text: ch, style: _style(size)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  bool shouldRepaint(_JacketPainter old) =>
      old.title != title || old.compact != compact;
}
