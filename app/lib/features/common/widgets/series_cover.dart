import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:yun_audiobook/app/providers.dart';
import 'package:yun_audiobook/core/logging.dart';
import 'package:yun_audiobook/features/common/book_tone.dart';
import 'package:yun_audiobook/features/common/widgets/cover_jacket.dart';

part 'series_cover.g.dart';

/// 封面文件的字节上限。封面本该是小图，真碰上几十 MB 的就放弃——
/// 不值得为一张装饰图在限速账号上耗带宽。
const int _maxCoverBytes = 4 * 1024 * 1024;

/// 封面字节，按 fsId 缓存，一次会话只从网盘取一次。
///
/// 走 `readRange` 一次读完，而不是把 dlink 丢给 `Image.network`：
/// dlink 有时效，过期后图片会变成一个静默失败的空白框，而封面小文件
/// 读完就与网络无关了，之后随便重建多少次都不再请求。
@Riverpod(keepAlive: true)
Future<Uint8List?> coverBytes(Ref ref, String fsId) async {
  final drive = ref.watch(servicesProvider).drive;
  try {
    final entry = (await drive.fetchMetadata([fsId]))[fsId];
    if (entry == null || entry.size <= 0) return null;
    if (entry.size > _maxCoverBytes) {
      Log.d('cover', '封面过大，改用占位：${entry.name}（${entry.size} 字节）');
      return null;
    }
    return Uint8List.fromList(await drive.readRange(fsId, 0, entry.size - 1));
  } on Object catch (e) {
    // 封面是纯装饰。取不到就用占位，绝不能让它影响加书或播放。
    Log.d('cover', '封面读取失败，改用占位：$e');
    return null;
  }
}

/// 这本书的主色与封面比例，界面按它染色（见 BookTheme）。
/// 没有封面、取不到或图片损坏时，用排版书封的底色。
@Riverpod(keepAlive: true)
Future<CoverLook> coverLook(
  Ref ref, {
  required String title,
  String? fsId,
  String? localPath,
}) async {
  try {
    final file = localPath == null ? null : File(localPath);
    final bytes = file != null && file.existsSync()
        ? await file.readAsBytes()
        : fsId == null || fsId.isEmpty
            ? null
            : await ref.watch(coverBytesProvider(fsId).future);
    if (bytes != null) return await readCoverLook(bytes);
  } on Object catch (e) {
    Log.d('cover', '取色失败，改用书封底色：$e');
  }
  return CoverLook(
    seed: JacketPalette.of(title).ground,
    aspectRatio: jacketAspectRatio,
  );
}

/// 排版书封与书架格子的宽高比。
const double jacketAspectRatio = 3 / 4;

/// 合集封面：有图显示图，没有就是排版书封（[CoverJacket]）。
///
/// 占位不能是统一图标：书架靠封面区分书，一屏十几本全是同一个图标，
/// 等于没有封面。
class SeriesCover extends ConsumerWidget {
  const SeriesCover({
    required this.title,
    required this.coverFsId,
    required this.width,
    required this.height,
    this.localPath,
    super.key,
    this.radius = 6,
  });

  final String title;
  final String? coverFsId;

  /// 本机封面文件（自动从媒体里取的、或用户手动选的），优先于网盘封面图。
  final String? localPath;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fsId = coverFsId;

    Widget child = CoverJacket(title: title, width: width, height: height);
    final local = localPath;
    if (local != null && File(local).existsSync()) {
      child = Image.file(
        File(local),
        width: width,
        height: height,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) =>
            CoverJacket(title: title, width: width, height: height),
      );
    } else if (fsId != null && fsId.isNotEmpty) {
      // 加载中与失败都落回占位，不放 spinner：封面区域一闪一闪比慢一点更难受
      final bytes = ref.watch(coverBytesProvider(fsId)).value;
      if (bytes != null) {
        child = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) =>
              CoverJacket(title: title, width: width, height: height),
        );
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: child),
    );
  }
}
