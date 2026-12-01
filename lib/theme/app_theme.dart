import 'package:material_ui/material_ui.dart';

import 'brand_colors.dart';
import 'tokens.dart';

/// 全局主题。
///
/// 色彩比例大致为：中性色 ~80%（背景、卡片、文字）、主色 ~15%（价格、选中态、
/// 主按钮）、辅色 ~5%（公交相关）。选中态统一用「淡底 + 主色描边」，不整块填充主色。
abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  // 主色为低饱和的「陶土色」，与 Logo 一致；暗色用暖炭黑，避免冷蓝黑和亮橙的冲突。
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFA35A3D),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFFBF1EB),
    onPrimaryContainer: Color(0xFF7A3F28),
    secondary: Color(0xFF3F6E6A),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDDEBE8),
    onSecondaryContainer: Color(0xFF23403C),
    error: Color(0xFFB3423A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8E3E0),
    onErrorContainer: Color(0xFF6E211B),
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
    inversePrimary: Color(0xFFE3AC8F),
    surfaceTint: Color(0x00000000),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE3AC8F),
    onPrimary: Color(0xFF2A1A12),
    primaryContainer: Color(0xFF3A2A22),
    onPrimaryContainer: Color(0xFFF2D3C2),
    secondary: Color(0xFF9CC5BE),
    onSecondary: Color(0xFF13201E),
    secondaryContainer: Color(0xFF22302E),
    onSecondaryContainer: Color(0xFFCFE3DF),
    error: Color(0xFFE39A8C),
    onError: Color(0xFF3B1510),
    errorContainer: Color(0xFF4A231D),
    onErrorContainer: Color(0xFFF6D6CF),
    surface: Color(0xFF221E1B),
    onSurface: Color(0xFFEEE7E0),
    onSurfaceVariant: Color(0xFFA9A098),
    surfaceContainerLowest: Color(0xFF141210),
    surfaceContainerLow: Color(0xFF1B1816),
    surfaceContainer: Color(0xFF25211E),
    surfaceContainerHigh: Color(0xFF2B2623),
    surfaceContainerHighest: Color(0xFF342E2A),
    outline: Color(0xFF6B625B),
    outlineVariant: Color(0xFF3A332E),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFEEE7E0),
    onInverseSurface: Color(0xFF1C1917),
    inversePrimary: Color(0xFFA35A3D),
    surfaceTint: Color(0x00000000),
  );

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark ? _darkScheme : _lightScheme;
    final textTheme = _textTheme(scheme.onSurface, scheme.onSurfaceVariant);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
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
          // 玻璃上的次要按钮：半透明白底 + 白描边
          backgroundColor: isDark
              ? const Color(0xFFFFF0E6).withValues(alpha: 0.07)
              : Colors.white.withValues(alpha: 0.55),
          side: BorderSide(
            color: isDark
                ? const Color(0xFFFFF0E6).withValues(alpha: 0.14)
                : scheme.outlineVariant,
          ),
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
      // 下拉菜单：大圆角 + 半透明 + 细白边，和玻璃控件一致
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            isDark
                ? const Color(0xFF2B2623).withValues(alpha: 0.96)
                : Colors.white.withValues(alpha: 0.96),
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(10),
          shadowColor: WidgetStatePropertyAll(
            Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
          ),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: isDark
                    ? const Color(0xFFFFF0E6).withValues(alpha: 0.10)
                    : Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
        ),
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(160, 42)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: Space.md),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.bodyMedium),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF2B2623) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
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
