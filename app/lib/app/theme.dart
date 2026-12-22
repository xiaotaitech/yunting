import 'package:flutter/material.dart';

/// 主题（cover-led-redesign）：界面自身只有黑白灰，操作控件用墨色；
/// 颜色只来自书——播放页、详情页头部、底部播放条由 BookTheme 局部染色。
///
/// 不打包字体（安装包要留在 jsDelivr 的 20MB 上限内）。界面文字一律系统无衬线，
/// 系统衬线体只用在没有封面的书的排版书封上（CoverJacket）：衬线就等于「书」。
abstract final class AppTheme {
  static ThemeData light() => from(
        const ColorScheme.light(
          primary: Color(0xFF1C1C1C),
          primaryContainer: Color(0xFFE6E6E6),
          onPrimaryContainer: Color(0xFF1C1C1C),
          secondaryContainer: Color(0xFFEDEDED),
          onSecondaryContainer: Color(0xFF1C1C1C),
          error: Color(0xFFB3261E),
          onSurface: Color(0xFF1C1C1C),
          onSurfaceVariant: Color(0xFF6A6A6A),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFF7F7F7),
          surfaceContainer: Color(0xFFF2F2F2),
          surfaceContainerHigh: Color(0xFFEDEDED),
          surfaceContainerHighest: Color(0xFFE2E2E2),
          outline: Color(0xFFA8A8A8),
          outlineVariant: Color(0xFFE6E6E6),
        ),
      );

  static ThemeData dark() => from(
        const ColorScheme.dark(
          primary: Color(0xFFEDEDED),
          onPrimary: Color(0xFF181818),
          primaryContainer: Color(0xFF3A3A3A),
          onPrimaryContainer: Color(0xFFEDEDED),
          secondaryContainer: Color(0xFF303030),
          onSecondaryContainer: Color(0xFFEDEDED),
          error: Color(0xFFF2B8B5),
          onError: Color(0xFF601410),
          surface: Color(0xFF181818),
          onSurface: Color(0xFFEDEDED),
          onSurfaceVariant: Color(0xFFA6A6A6),
          surfaceContainerLowest: Color(0xFF121212),
          surfaceContainerLow: Color(0xFF1F1F1F),
          surfaceContainer: Color(0xFF242424),
          surfaceContainerHigh: Color(0xFF2B2B2B),
          surfaceContainerHighest: Color(0xFF383838),
          outline: Color(0xFF6E6E6E),
          outlineVariant: Color(0xFF303030),
        ),
      );

  /// 由一套配色生成完整主题。BookTheme 用它把书的色调变成局部主题。
  static ThemeData from(ColorScheme scheme) {
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme;
    final rounded12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      hintColor: scheme.onSurfaceVariant,
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
        titleLarge:
            text.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        width: 308,
        shape: const RoundedRectangleBorder(),
      ),
      listTileTheme: ListTileThemeData(shape: rounded12),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: rounded12),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: rounded12),
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded12,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
