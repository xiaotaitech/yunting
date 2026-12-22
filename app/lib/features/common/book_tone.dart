/// 从封面取色，并推导出可读的一套配色（cover-led-redesign D1、D2）。
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 一张封面给界面的两样东西：主色与原图宽高比。
class CoverLook {
  const CoverLook({required this.seed, required this.aspectRatio});

  final Color seed;

  /// 宽 ÷ 高。播放页按它放大封面，不裁掉图。
  final double aspectRatio;
}

/// 灰度封面的主色。
const neutralSeed = Color(0xFF808080);

/// 解码封面并取主色。图片损坏时抛异常，由调用方退回排版书封。
Future<CoverLook> readCoverLook(Uint8List bytes) async {
  late double aspect;
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (w, h) {
      aspect = w / h;
      // 取色用不着原图，最长边 48 像素足够，解码与统计都是毫秒级
      return w >= h
          ? ui.TargetImageSize(width: math.min(w, 48))
          : ui.TargetImageSize(height: math.min(h, 48));
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    image.dispose();
    return CoverLook(
      seed: dominantColor(data!.buffer.asUint8List()),
      aspectRatio: aspect,
    );
  } finally {
    codec.dispose();
  }
}

/// RGBA 像素里最有代表性的颜色。
///
/// 按色相分 24 桶，以「饱和度 × 明度」加权，取相邻三桶合计最重的一段求平均：
/// 封面常是大片白底加一块颜色，直接平均只会得到灰。有彩色的像素不到 5% 时
/// 当作灰度封面返回 [neutralSeed]，不臆造颜色。
Color dominantColor(Uint8List rgba) {
  const bins = 24;
  final weight = List<double>.filled(bins, 0);
  final sum = List.generate(bins, (_) => [0.0, 0.0, 0.0]);
  var pixels = 0;
  var colored = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    pixels++;
    final hsv = HSVColor.fromColor(
      Color.fromARGB(255, rgba[i], rgba[i + 1], rgba[i + 2]),
    );
    if (hsv.saturation < 0.18 || hsv.value < 0.12) continue;
    colored++;
    final bin = (hsv.hue / 360 * bins).floor() % bins;
    final w = hsv.saturation * hsv.value;
    weight[bin] += w;
    for (var c = 0; c < 3; c++) {
      sum[bin][c] += rgba[i + c] * w;
    }
  }
  if (pixels == 0 || colored / pixels < 0.05) return neutralSeed;

  List<int> around(int b) => [(b - 1 + bins) % bins, b, (b + 1) % bins];
  double total(int b) => around(b).fold(0, (a, i) => a + weight[i]);
  var best = 0;
  for (var b = 1; b < bins; b++) {
    if (total(b) > total(best)) best = b;
  }
  final w = total(best);
  int channel(int c) =>
      (around(best).fold<double>(0, (a, i) => a + sum[i][c]) / w).round();
  return Color.fromARGB(255, channel(0), channel(1), channel(2));
}

/// WCAG 对比度，1–21。
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// 由主色推出整套配色：只保留色相与受限的饱和度，明度由主题决定，
/// 文字从起点逐步加深（亮色）或提亮（深色），直到够对比度为止。
///
/// 不直接拿主色当背景：纯黄、纯蓝的封面上总有一边的字读不清。
ColorScheme bookScheme(Color seed, Brightness brightness) {
  final hsl = HSLColor.fromColor(seed);
  final dark = brightness == Brightness.dark;
  // 亮色底上饱和度稍高，红书就成了糖果粉，所以压得比深色更低
  final saturation = hsl.saturation < 0.06
      ? 0.0
      : math.min(hsl.saturation, dark ? 0.42 : 0.36);
  Color tone(double lightness) =>
      HSLColor.fromAHSL(1, hsl.hue, saturation, lightness).toColor();

  final ground = tone(dark ? 0.15 : 0.84);
  Color readable(double from, double ratio) {
    var l = from;
    while (contrastRatio(tone(l), ground) < ratio && l > 0 && l < 1) {
      l = (l + (dark ? 0.01 : -0.01)).clamp(0.0, 1.0);
    }
    return tone(l);
  }

  final ink = readable(dark ? 0.93 : 0.14, 7);
  final muted = readable(dark ? 0.70 : 0.34, 4.5);
  Color layer(double amount) => Color.lerp(ground, ink, amount)!;

  final base = dark ? const ColorScheme.dark() : const ColorScheme.light();
  return base.copyWith(
    primary: ink,
    onPrimary: ground,
    primaryContainer: layer(0.14),
    onPrimaryContainer: ink,
    secondaryContainer: layer(0.10),
    onSecondaryContainer: ink,
    surface: ground,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: ground,
    surfaceContainerLow: layer(0.04),
    surfaceContainer: layer(0.07),
    surfaceContainerHigh: layer(0.10),
    surfaceContainerHighest: layer(0.18),
    outline: layer(0.45),
    outlineVariant: layer(0.14),
    // 红字压在别的颜色上未必读得清，染色区域里的报错靠图标与文案表达
    error: ink,
    onError: ground,
  );
}
