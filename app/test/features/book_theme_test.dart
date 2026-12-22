import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yun_audiobook/app/theme.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/features/common/book_tone.dart';
import 'package:yun_audiobook/features/common/widgets/book_theme.dart';
import 'package:yun_audiobook/features/common/widgets/series_cover.dart';

void main() {
  final series = Series(
    id: 's',
    folderPath: '/s',
    title: '活着',
    addedAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  // 回归：过渡的起点用了 Theme.of(context)（本地化过的，文字样式 inherit 不同），
  // 与新主题插值时抛错，整个页头变成报错页
  testWidgets('取到颜色后从中性色平滑过渡，途中不报错', (tester) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final look = Completer<CoverLook>();
      late ThemeData seen;
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(mode),
          overrides: [
            coverLookProvider(title: '活着').overrideWith((_) => look.future),
          ],
          child: MaterialApp(
            themeAnimationDuration: Duration.zero,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode,
            home: BookTheme(
              series: series,
              child: Builder(
                builder: (context) {
                  seen = Theme.of(context);
                  return Scaffold(
                      body: Text('字', style: seen.textTheme.titleLarge));
                },
              ),
            ),
          ),
        ),
      );
      final neutral = seen.colorScheme.surface;
      expect(HSLColor.fromColor(neutral).saturation, 0);

      const seed = Color(0xFFB02020);
      look.complete(const CoverLook(seed: seed, aspectRatio: 1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(
        seen.colorScheme.surface,
        bookScheme(seed, seen.brightness).surface,
      );
    }
  });

  testWidgets('更换封面：旧颜色、取色中、新颜色三段都不报错', (tester) async {
    final second = Completer<CoverLook>();
    Widget app(Series s) => ProviderScope(
          overrides: [
            coverLookProvider(title: '活着').overrideWith(
              (_) async => const CoverLook(
                seed: Color(0xFFB02020),
                aspectRatio: 1,
              ),
            ),
            coverLookProvider(title: '活着', localPath: '/new.img')
                .overrideWith((_) => second.future),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: BookTheme(
              series: s,
              child: const Scaffold(body: Text('字')),
            ),
          ),
        );
    await tester.pumpWidget(app(series));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(series.copyWith(coverLocalPath: '/new.img')));
    await tester.pump(const Duration(milliseconds: 100));
    second.complete(
      const CoverLook(seed: Color(0xFF2050B0), aspectRatio: 1),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
    }
  });
}
