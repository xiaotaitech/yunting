import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yun_audiobook/data/local/database.dart';
import 'package:yun_audiobook/domain/entities.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> seed(List<int> sizes, {int? firstMs}) async {
    await db.seriesDao.upsertSeries(
      Series(
        id: 's',
        folderPath: '/s',
        title: 's',
        addedAt: DateTime(2026),
        updatedAt: DateTime(2026),
        episodeCount: sizes.length,
      ),
    );
    await db.seriesDao.replaceEpisodes('s', [
      for (final (i, size) in sizes.indexed)
        Episode(
          id: 's$i',
          seriesId: 's',
          fsId: 'f$i',
          path: '/s/$i',
          title: '$i',
          fileName: '$i.mp3',
          size: size,
          orderIndex: i,
          durationMs: i == 0 ? firstMs : null,
        ),
    ]);
  }

  Future<void> listen(int index, int ms, {bool? finished}) =>
      db.seriesDao.updateProgress(
        seriesId: 's',
        episodeIndex: index,
        positionMs: ms,
        deviceId: 'd',
        finished: finished,
      );

  Future<double?> read() async =>
      (await db.seriesDao.watchProgress().first)['s'];

  test('第 1 章刚开播：接近 0，不是 20%', () async {
    await seed([100, 100, 100, 100, 100], firstMs: 1000000);
    await listen(0, 1000);
    expect(await read(), lessThan(0.001));
  });

  test('按体量而不是章数：短序章听完只占一点点', () async {
    await seed([10, 90]);
    await listen(1, 0);
    expect(await read(), closeTo(0.1, 1e-9));
  });

  test('加上当前章内的位置', () async {
    await seed([50, 50], firstMs: 1000);
    await listen(0, 500);
    expect(await read(), closeTo(0.25, 1e-9));
  });

  test('听完是 100%，没有章节的书不给数', () async {
    await seed([50, 50]);
    await listen(1, 0, finished: true);
    expect(await read(), 1);
    await seed([]);
    expect(await read(), isNull);
  });

  test('进度一变就推新值', () async {
    await seed([50, 50]);
    final values = <double?>[];
    final sub = db.seriesDao.watchProgress().listen((m) => values.add(m['s']));
    await pumpEventQueue();
    await listen(1, 0);
    await pumpEventQueue();
    await sub.cancel();
    expect(values, [0, 0.5]);
  });
}
