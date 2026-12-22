import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yun_audiobook/app/providers.dart';
import 'package:yun_audiobook/app/theme.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/features/common/format.dart';
import 'package:yun_audiobook/features/common/widgets/cover_jacket.dart';
import 'package:yun_audiobook/features/library/widgets/series_header.dart';
import 'package:yun_audiobook/features/player/widgets/sheet_shell.dart';
import 'package:yun_audiobook/features/shelf/widgets/shelf_grid.dart';
import 'package:yun_audiobook/l10n/l10n.dart';
import 'package:yun_audiobook/playback/playback_session.dart';

Series book(
  String id, {
  String title = '活着',
  int index = 0,
  DateTime? playedAt,
  bool finished = false,
  bool missing = false,
}) =>
    Series(
      id: id,
      folderPath: '/$id',
      title: title,
      addedAt: DateTime(2026),
      updatedAt: DateTime(2026),
      episodeCount: 5,
      currentEpisodeIndex: index,
      lastPlayedAt: playedAt,
      finished: finished,
      sourceMissing: missing,
    );

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(411, 900),
  double textScale = 1,
  Map<String, double> progress = const {},
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        shelfProgressProvider.overrideWith((_) => Stream.value(progress)),
        playbackProvider
            .overrideWith((_) => Stream.value(PlaybackSnapshot.empty)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Widget grid(List<Series> shelf) => ShelfGrid(
      shelf: shelf,
      selecting: false,
      selected: const {},
      onToggle: (_) {},
      onLongPress: (_) {},
    );

void main() {
  group('排版书封', () {
    test('书名在停顿处分成主书名与副题，标点不印', () {
      expect(splitTitle('人类简史：从动物到上帝'), (main: '人类简史', sub: '从动物到上帝'));
      expect(splitTitle('明朝那些事儿 第一部'), (main: '明朝那些事儿', sub: '第一部'));
      expect(splitTitle('《活着》'), (main: '活着', sub: ''));
      expect(splitTitle('……'), (main: '……', sub: ''));
      expect(splitTitle('！？'), (main: '书', sub: ''));
    });

    test('首字跳过符号', () => expect(initialOf('%90的不舒服'), '9'));

    testWidgets('超长、空、纯符号、拉丁字母的书名都画得出来', (tester) async {
      for (final title in [
        '一' * 200,
        '人类简史：${'从动物到上帝' * 30}',
        '',
        '！？',
        'The Extraordinarily Long Chronicle of Everything ' * 5,
        'Supercalifragilisticexpialidocious',
        '📚🎧',
      ]) {
        for (final width in [44.0, 100.0, 300.0]) {
          await pump(
            tester,
            Center(
              child: CoverJacket(
                title: title,
                width: width,
                height: width * 4 / 3,
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$title @ $width');
        }
      }
    });
  });

  group('封面网格', () {
    int columns(WidgetTester tester) =>
        (tester.widget<GridView>(find.byType(GridView)).gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount;

    testWidgets('常见手机宽度都是三列，大字号长书名不溢出', (tester) async {
      final shelf = [
        for (var i = 0; i < 7; i++)
          book('$i', title: '一本书名特别特别长长长长长长长长的书 $i', playedAt: DateTime(2026)),
      ];
      for (final width in [320.0, 360.0, 393.0, 411.0, 430.0]) {
        for (final scale in [1.0, 1.15, 1.3, 2.0]) {
          await pump(
            tester,
            grid(shelf),
            size: Size(width, 900),
            textScale: scale,
          );
          expect(tester.takeException(), isNull, reason: '$width × $scale');
          expect(columns(tester), 3, reason: '$width');
        }
      }
    });

    testWidgets('没听过的不画进度条；听过的按体量进度画', (tester) async {
      await pump(
        tester,
        grid([book('new'), book('old', index: 1, playedAt: DateTime(2026))]),
        progress: {'new': 0, 'old': 0.07},
      );
      final bars = tester.widgetList<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bars.map((b) => b.value), [0.07]);
      expect(find.text('共 5 章'), findsOneWidget);
      expect(find.text('第 2 / 5 章'), findsOneWidget);
    });

    testWidgets('听完与源文件丢失各有说明', (tester) async {
      await pump(
        tester,
        grid([
          book('a', index: 4, playedAt: DateTime(2026), finished: true),
          book('b', missing: true),
        ]),
      );
      expect(find.text('已听完'), findsOneWidget);
      expect(find.text('源文件不可用'), findsOneWidget);
    });
  });

  testWidgets('详情页主按钮按听到哪里改说法', (tester) async {
    const episode = Episode(
      id: 'e',
      seriesId: 's',
      fsId: 'f',
      path: '/s/1',
      title: '第1章',
      fileName: '1.mp3',
      size: 1,
      orderIndex: 0,
    );
    for (final (s, label) in [
      (book('s'), '开始收听'),
      (book('s', playedAt: DateTime(2026)), '继续收听'),
      (book('s', playedAt: DateTime(2026), finished: true), '从头再听'),
    ]) {
      await pump(tester, SeriesHeader(series: s, episodes: const [episode]));
      expect(find.widgetWithText(FilledButton, label), findsOneWidget);
    }
    await pump(
      tester,
      SeriesHeader(series: book('s', missing: true), episodes: const [episode]),
    );
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('九档倍速在小屏上不用滚动就全部可见，当前档标出', (tester) async {
    await pump(
      tester,
      Align(
        alignment: Alignment.bottomCenter,
        child: SheetShell(
          title: '播放速度',
          children: [
            ChoiceGrid(
              children: [
                for (var i = 1; i <= 9; i++)
                  SheetChoice(label: '${i}x', selected: i == 3, onTap: () {}),
              ],
            ),
          ],
        ),
      ),
      size: const Size(360, 640),
    );
    for (var i = 1; i <= 9; i++) {
      expect(find.text('${i}x').hitTestable(), findsOneWidget);
    }
    expect(
      tester
          .widgetList<SheetChoice>(find.byType(SheetChoice))
          .where((c) => c.selected),
      hasLength(1),
    );
  });

  test('剩余时间：课程说「整门」，书说「全书」，不足一分钟不报数字', () {
    final l = lookupAppLocalizations(const Locale('zh'));
    const long = Duration(hours: 3, minutes: 20);
    expect(formatLeft(l, SeriesKind.audiobook, long), '全书约剩 3 小时 20 分');
    expect(
      formatLeft(l, SeriesKind.course, const Duration(minutes: 5)),
      '整门约剩 5 分钟',
    );
    expect(
      formatLeft(l, SeriesKind.audiobook, const Duration(seconds: 20)),
      '快听完了',
    );
  });
}
