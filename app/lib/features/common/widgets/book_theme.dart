import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yun_audiobook/app/theme.dart';
import 'package:yun_audiobook/domain/entities.dart';
import 'package:yun_audiobook/features/common/book_tone.dart';
import 'package:yun_audiobook/features/common/widgets/series_cover.dart';

/// 把 [child] 染上这本书封面的色调（cover-led-redesign D3）。
///
/// 子组件照常读 `Theme.of(context)`，不用知道颜色从哪来；从这里打开的底部弹层
/// 会继承同一套主题。封面还没解码出来时先是中性色，取到后过渡过去。
class BookTheme extends ConsumerWidget {
  const BookTheme({required this.series, required this.child, super.key});

  final Series series;
  final Widget child;

  /// 底部播放条一秒重建好几次，主题不能每次重新生成。
  static final _themes = <(Color, Brightness), ThemeData>{};
  static final Map<Brightness, ThemeData> _neutral = {
    Brightness.light: AppTheme.light(),
    Brightness.dark: AppTheme.dark(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref
        .watch(
          coverLookProvider(
            title: series.title,
            fsId: series.coverFsId,
            localPath: series.coverLocalPath,
          ),
        )
        .value;
    final brightness = Theme.of(context).brightness;
    // 过渡的起点必须也是 AppTheme 直接生成的：Theme.of 给的那份经过本地化，
    // 文字样式的 inherit 不同，两者插值会抛错
    return AnimatedTheme(
      duration: const Duration(milliseconds: 300),
      data: look == null
          ? _neutral[brightness]!
          : _themes[(look.seed, brightness)] ??=
              AppTheme.from(bookScheme(look.seed, brightness)),
      child: child,
    );
  }
}
