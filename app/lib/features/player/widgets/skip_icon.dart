import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 快退/快进 15 秒的图标。
///
/// Material 只有 replay_5 / replay_10 / replay_30，没有 15 秒那一款。曾经用
/// Icons.replay 叠一个「15」，但它的箭头伸进圆心，和数字压在一起。这里自己画：
/// 箭头在圆环缺口上，圆心整个留给数字。
class SkipIcon extends StatelessWidget {
  const SkipIcon({required this.forward, super.key});

  final bool forward;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final size = iconTheme.size ?? 24;
    final color = iconTheme.color ?? Theme.of(context).colorScheme.onSurface;
    return CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(color: color, forward: forward),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            '15',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color, required this.forward});

  final Color color;
  final bool forward;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final radius = s * 0.41;
    final stroke = s * 0.075;
    if (!forward) {
      canvas
        ..translate(s, 0)
        ..scale(-1, 1);
    }
    // 顺时针转一圈，停在正上方偏左，缺口处接箭头
    const gap = 0.75;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + gap,
      math.pi * 2 - gap,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt,
    );
    final top = center.dy - radius;
    final half = s * 0.13;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - s * 0.01, top - half)
        ..lineTo(center.dx + s * 0.18, top)
        ..lineTo(center.dx - s * 0.01, top + half)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.forward != forward;
}
