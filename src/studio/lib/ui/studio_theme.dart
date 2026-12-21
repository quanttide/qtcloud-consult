import 'package:flutter/material.dart';

/// 原型取色：浅绿底、深绿主色、描边卡片。
class StudioColors {
  const StudioColors._();

  /// 页面底色。
  static const background = Color(0xFFF7FAF6);

  /// 侧边栏底色。
  static const sidebar = Color(0xFFEFF4EE);

  /// 卡片与输入框底色。
  static const surface = Color(0xFFFFFFFF);

  /// 弹窗底色。
  static const dialog = Color(0xFFFAFCF9);

  /// 卡片与分区描边。
  static const border = Color(0xFFDCE6DD);

  /// 输入框描边。
  static const inputBorder = Color(0xFFCBD8CE);

  /// 正文颜色。
  static const ink = Color(0xFF202E28);

  /// 次要文字。
  static const muted = Color(0xFF617168);

  /// 主色（按钮 / 选中 / 进度）。
  static const primary = Color(0xFF126C50);

  /// 深一档主色。
  static const primaryDark = Color(0xFF09543E);

  /// 选中底色。
  static const selected = Color(0xFFD6EADB);

  /// 选中文字。
  static const selectedInk = Color(0xFF105C42);

  /// 横幅渐变起点 / 终点。
  static const bannerStart = Color(0xFFDEEFE2);
  static const bannerEnd = Color(0xFFEFF6EB);

  /// 方案卡片底色。
  static const softCard = Color(0xFFEFF5EE);

  /// 分割线。
  static const divider = Color(0xFFE2EAE2);

  /// 警示 / 阻塞 / 删除。
  static const warn = Color(0xFFB45231);

  /// 轻提示（SnackBar）底色。
  static const toast = Color(0xFF203B30);

  /// 弹窗遮罩。
  static const scrim = Color(0x6610291E);
}

/// 参考 `prototype-studio.html` 的 Studio 主题。
ThemeData buildStudioTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: StudioColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: StudioColors.primary,
        onPrimary: Colors.white,
        primaryContainer: StudioColors.selected,
        onPrimaryContainer: StudioColors.selectedInk,
        secondary: StudioColors.primary,
        onSecondary: Colors.white,
        secondaryContainer: StudioColors.selected,
        onSecondaryContainer: StudioColors.selectedInk,
        surface: StudioColors.background,
        onSurface: StudioColors.ink,
        onSurfaceVariant: StudioColors.muted,
        outline: const Color(0xFFCAD8CF),
        outlineVariant: StudioColors.border,
        error: StudioColors.warn,
      );

  final baseText = ThemeData.light(useMaterial3: true).textTheme.apply(
    bodyColor: StudioColors.ink,
    displayColor: StudioColors.ink,
  );
  final textTheme = baseText.copyWith(
    headlineMedium: baseText.headlineMedium?.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w700,
      height: 1.3,
      color: StudioColors.ink,
    ),
    headlineSmall: baseText.headlineSmall?.copyWith(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: StudioColors.ink,
    ),
    titleLarge: baseText.titleLarge?.copyWith(
      fontSize: 19,
      fontWeight: FontWeight.w600,
      color: StudioColors.ink,
    ),
    titleMedium: baseText.titleMedium?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: StudioColors.ink,
    ),
    titleSmall: baseText.titleSmall?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: StudioColors.ink,
    ),
    bodyLarge: baseText.bodyLarge?.copyWith(
      fontSize: 15,
      height: 1.65,
      color: StudioColors.ink,
    ),
    bodyMedium: baseText.bodyMedium?.copyWith(
      fontSize: 14,
      height: 1.65,
      color: StudioColors.ink,
    ),
    bodySmall: baseText.bodySmall?.copyWith(
      fontSize: 12,
      height: 1.5,
      color: StudioColors.muted,
    ),
    labelLarge: baseText.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    labelMedium: baseText.labelMedium?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
    ),
  );

  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(9)),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 15, vertical: 11);
  const buttonTextStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: StudioColors.background,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: StudioColors.background,
      foregroundColor: StudioColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: StudioColors.ink,
      ),
      iconTheme: IconThemeData(color: StudioColors.ink),
      actionsIconTheme: IconThemeData(color: StudioColors.primary),
    ),
    cardTheme: CardThemeData(
      color: StudioColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: StudioColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: StudioColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFB9D2C5),
        disabledForegroundColor: Colors.white70,
        elevation: 0,
        shape: buttonShape,
        padding: buttonPadding,
        minimumSize: const Size(0, 40),
        textStyle: buttonTextStyle,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: StudioColors.ink,
        backgroundColor: StudioColors.surface,
        side: const BorderSide(color: Color(0xFFCAD8CF)),
        shape: buttonShape,
        padding: buttonPadding,
        minimumSize: const Size(0, 40),
        textStyle: buttonTextStyle,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: StudioColors.primary,
        shape: buttonShape,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        minimumSize: const Size(0, 36),
        textStyle: buttonTextStyle.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: StudioColors.surface,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      hintStyle: const TextStyle(color: Color(0xFF8A968F)),
      helperStyle: const TextStyle(
        color: StudioColors.muted,
        fontSize: 12,
        height: 1.4,
      ),
      errorStyle: const TextStyle(
        color: StudioColors.warn,
        fontSize: 12,
        height: 1.4,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StudioColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StudioColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StudioColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StudioColors.warn),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: StudioColors.warn, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: StudioColors.dialog,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      titleTextStyle: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: StudioColors.ink,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.65,
        color: StudioColors.ink,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    ),
    dividerTheme: const DividerThemeData(
      color: StudioColors.divider,
      thickness: 1,
      space: 18,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: StudioColors.toast,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: StudioColors.primary,
    ),
  );
}
