import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yun_audiobook/features/common/book_tone.dart';

Uint8List pixels(Map<Color, int> counts) => Uint8List.fromList([
      for (final MapEntry(key: c, value: n) in counts.entries)
        for (var i = 0; i < n; i++) ...[
          (c.r * 255).round(),
          (c.g * 255).round(),
          (c.b * 255).round(),
          255,
        ],
    ]);

double hueOf(Color c) => HSLColor.fromColor(c).hue;

void main() {
  test('白底上的一块红：取到红，不是平均出来的粉灰', () {
    final c = dominantColor(
      pixels({Colors.white: 80, const Color(0xFFB02020): 20}),
    );
    expect(c, const Color(0xFFB02020));
  });

  test('跨 0° 的红色不会被拆成两半输给蓝色', () {
    final c = dominantColor(
      pixels({
        const Color(0xFFC0201A): 30,
        const Color(0xFFC01A28): 30,
        const Color(0xFF2030C0): 40,
      }),
    );
    expect(c.r, greaterThan(c.b));
  });

  test('灰度封面：中性，不臆造颜色', () {
    final c = dominantColor(
      pixels({Colors.white: 50, Colors.black: 30, const Color(0xFF777777): 20}),
    );
    expect(c, neutralSeed);
    for (final b in Brightness.values) {
      expect(HSLColor.fromColor(bookScheme(c, b).surface).saturation, 0);
    }
    expect(dominantColor(Uint8List(0)), neutralSeed);
  });

  test('红书与蓝书的底色保持各自的色相', () {
    for (final b in Brightness.values) {
      final red = bookScheme(const Color(0xFFB02020), b).surface;
      final blue = bookScheme(const Color(0xFF2050B0), b).surface;
      expect(hueOf(red), anyOf(lessThan(10), greaterThan(350)));
      expect(hueOf(blue), closeTo(220, 10));
    }
  });

  test('任何主色下正文 ≥ 7:1、次要文字 ≥ 4.5:1', () {
    final seeds = [
      Colors.black,
      Colors.white,
      const Color(0xFFFFFF00),
      const Color(0xFF0000FF),
      for (var h = 0; h < 360; h += 10)
        HSLColor.fromAHSL(1, h.toDouble(), 1, 0.5).toColor(),
    ];
    for (final seed in seeds) {
      for (final b in Brightness.values) {
        final s = bookScheme(seed, b);
        expect(
          contrastRatio(s.onSurface, s.surface),
          greaterThanOrEqualTo(7),
          reason: '$seed $b',
        );
        expect(
          contrastRatio(s.onSurfaceVariant, s.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$seed $b',
        );
      }
    }
  });

  testWidgets('坏图片抛异常，由调用方退回书封', (tester) async {
    await tester.runAsync(() async {
      await expectLater(
        readCoverLook(Uint8List.fromList([1, 2, 3])),
        throwsA(anything),
      );
    });
  });
}
