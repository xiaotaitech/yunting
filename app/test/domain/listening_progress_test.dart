import 'package:flutter_test/flutter_test.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/domain/listening_progress.dart';

Episode ep(int i, {int size = 100, int? seconds}) => Episode(
      id: '$i',
      seriesId: 's',
      fsId: 'f$i',
      path: '/s/$i',
      title: '第$i章',
      fileName: '$i.mp3',
      size: size,
      orderIndex: i,
      durationMs: seconds == null ? null : seconds * 1000,
    );

void main() {
  group('remainingInSeries', () {
    test('时长都已知：当前章剩余加后面各章', () {
      final left = remainingInSeries(
        [ep(0, seconds: 60), ep(1, seconds: 100), ep(2, seconds: 40)],
        index: 1,
        position: const Duration(seconds: 30),
      );
      expect(left, const Duration(seconds: 110));
    });

    test('只有一章已知：其余按体量估算', () {
      final left = remainingInSeries(
        [ep(0, seconds: 60), ep(1, size: 200), ep(2, size: 50)],
        index: 0,
        position: Duration.zero,
      );
      expect(left, const Duration(seconds: 60 + 120 + 30));
    });

    test('2 倍速时减半', () {
      final left = remainingInSeries(
        [ep(0, seconds: 60), ep(1, seconds: 60)],
        index: 0,
        position: Duration.zero,
        speed: 2,
      );
      expect(left, const Duration(seconds: 60));
    });

    test('时长全部未知、序号越界、空书：不给数字', () {
      expect(
        remainingInSeries([ep(0)], index: 0, position: Duration.zero),
        isNull,
      );
      expect(
        remainingInSeries([ep(0, seconds: 9)],
            index: 3, position: Duration.zero),
        isNull,
      );
      expect(remainingInSeries([], index: 0, position: Duration.zero), isNull);
    });

    test('位置超过记录的时长时不出现负数', () {
      final left = remainingInSeries(
        [ep(0, seconds: 60)],
        index: 0,
        position: const Duration(seconds: 70),
      );
      expect(left, Duration.zero);
    });
  });

  test('Series.progress：正在听第 1 章不算听完一章，听完才是 100%', () {
    final s = Series(
      id: 's',
      folderPath: '/s',
      title: 's',
      addedAt: DateTime(2026),
      updatedAt: DateTime(2026),
      episodeCount: 5,
    );
    expect(s.progress, 0);
    expect(s.copyWith(currentEpisodeIndex: 2).progress, closeTo(0.4, 1e-9));
    expect(s.copyWith(currentEpisodeIndex: 4, finished: true).progress, 1);
  });
}
