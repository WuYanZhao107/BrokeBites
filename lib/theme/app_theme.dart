import 'package:material_ui/material_ui.dart';

import 'brand_colors.dart';
import 'tokens.dart';

/// 全局主题。
///
/// 色彩比例大致为：中性色 ~80%（背景、卡片、文字）、主色 ~15%（价格、选中态、
/// 主按钮）、辅色 ~5%（公交相关）。
abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFC2410C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFFEDD5),
    onPrimaryContainer: Color(0xFF7C2D12),
    secondary: Color(0xFF0F766E),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCCFBF1),
    onSecondaryContainer: Color(0xFF134E4A),
    error: Color(0xFFB91C1C),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF7F1D1D),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF1C1917),
    onSurfaceVariant: Color(0xFF57534E),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFAF7F2),
    surfaceContainer: Color(0xFFF5F2ED),
    surfaceContainerHigh: Color(0xFFF0ECE6),
    surfaceContainerHighest: Color(0xFFE9E4DD),
    outline: Color(0xFFA8A29E),
    outlineVariant: Color(0xFFE7E5E4),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF292524),
    onInverseSurface: Color(0xFFF5F5F4),
    inversePrimary: Color(0xFFFDBA74),
    surfaceTint: Color(0x00000000),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFB923C),
    onPrimary: Color(0xFF1C1917),
    primaryContainer: Color(0xFF431407),
    onPrimaryContainer: Color(0xFFFED7AA),
    secondary: Color(0xFF2DD4BF),
    onSecondary: Color(0xFF042F2E),
    secondaryContainer: Color(0xFF134E4A),
    onSecondaryContainer: Color(0xFFCCFBF1),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF7F1D1D),
    onErrorContainer: Color(0xFFFEE2E2),
    surface: Color(0xFF1A1816),
    onSurface: Color(0xFFF5F5F4),
    onSurfaceVariant: Color(0xFFA8A29E),
    surfaceContainerLowest: Color(0xFF0F0E0D),
    surfaceContainerLow: Color(0xFF151311),
    surfaceContainer: Color(0xFF1F1C1A),
    surfaceContainerHigh: Color(0xFF24211E),
    surfaceContainerHighest: Color(0xFF2E2A27),
    outline: Color(0xFF57534E),
    outlineVariant: Color(0xFF2E2A27),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF5F5F4),
    onInverseSurface: Color(0xFF1C1917),
    inversePrimary: Color(0xFFC2410C),
    surfaceTint: Color(0x00000000),
  );

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark ? _darkScheme : _lightScheme;
    final textTheme = _textTheme(scheme.onSurface, scheme.onSurfaceVariant);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.md),
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLow,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          shape: buttonShape,
          side: BorderSide(color: scheme.outline),
          foregroundColor: scheme.onSurface,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: buttonShape,
      ),
      extensions: [isDark ? BrandColors.dark : BrandColors.light],
    );
  }

  /// 字号层级（字号 / 行高）：24/32 → 20/28 → 16/24 → 14/22 → 12/18 → 11/16。
  static TextTheme _textTheme(Color onSurface, Color muted) {
    TextStyle style(
      double size,
      double lineHeight,
      FontWeight weight, {
      Color? color,
      double letterSpacing = 0,
    }) {
      return TextStyle(
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color ?? onSurface,
      );
    }

    return TextTheme(
      headlineMedium: style(28, 36, FontWeight.w800, letterSpacing: -0.4),
      headlineSmall: style(24, 32, FontWeight.w800, letterSpacing: -0.3),
      titleLarge: style(20, 28, FontWeight.w700, letterSpacing: -0.2),
      titleMedium: style(16, 24, FontWeight.w700),
      titleSmall: style(15, 22, FontWeight.w600),
      bodyLarge: style(16, 24, FontWeight.w400),
      bodyMedium: style(14, 22, FontWeight.w400),
      bodySmall: style(12, 18, FontWeight.w400, color: muted),
      labelLarge: style(14, 20, FontWeight.w600),
      labelMedium: style(13, 18, FontWeight.w600),
      labelSmall: style(11, 16, FontWeight.w600, letterSpacing: 0.2),
    );
  }
}

/// 统一的输入框样式：填充背景 + 聚焦时主色描边（边框颜色有过渡动画）。
InputDecoration fieldDecoration(
  BuildContext context, {
  String? label,
  String? hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  bool dense = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md + 2),
        borderSide: width == 0
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );

  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: scheme.surfaceContainerHigh,
    isDense: dense,
    contentPadding: EdgeInsets.symmetric(
      horizontal: Space.lg,
      vertical: dense ? Space.md : Space.lg,
    ),
    hintStyle: TextStyle(color: scheme.onSurfaceVariant),
    border: border(Colors.transparent, 0),
    enabledBorder: border(Colors.transparent, 0),
    focusedBorder: border(scheme.primary, 2),
    errorBorder: border(scheme.error, 1.5),
    focusedErrorBorder: border(scheme.error, 2),
  );
}
