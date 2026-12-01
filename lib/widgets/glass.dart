import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// 液态玻璃容器：背景模糊 + 半透明渐变 + 细描边 + 顶部高光。
///
/// Web 上没有真正的折射，用模糊和渐变模拟；暗色模式用暖炭色玻璃。
/// [opacity] 越大越不透明，放长列表、详情这类大块文字时用 [GlassLevel.strong]。
enum GlassLevel { light, regular, strong }

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(Radii.lg)),
    this.circle = false,
    this.level = GlassLevel.regular,
    this.padding,
    this.shadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool circle;
  final GlassLevel level;
  final EdgeInsetsGeometry? padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (top, bottom) = switch ((dark, level)) {
      (false, GlassLevel.light) => (0.62, 0.42),
      (false, GlassLevel.regular) => (0.78, 0.60),
      (false, GlassLevel.strong) => (0.90, 0.82),
      (true, GlassLevel.light) => (0.62, 0.50),
      (true, GlassLevel.regular) => (0.76, 0.66),
      (true, GlassLevel.strong) => (0.90, 0.86),
    };
    final topColor = dark
        ? const Color(0xFF443C36).withValues(alpha: top)
        : Colors.white.withValues(alpha: top);
    final bottomColor = dark
        ? const Color(0xFF1C1917).withValues(alpha: bottom)
        : const Color(0xFFFFFCFA).withValues(alpha: bottom);
    final borderColor = dark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.white.withValues(alpha: 0.75);

    final shape = circle ? BoxShape.circle : BoxShape.rectangle;
    final radius = circle ? null : borderRadius;

    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ),
        border: Border.all(color: borderColor),
      ),
      // 顶部高光：一条很淡的内侧亮边，让玻璃有厚度
      position: DecorationPosition.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: shape,
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [
              Colors.white.withValues(alpha: dark ? 0.05 : 0.35),
              Colors.white.withValues(alpha: 0),
            ],
          ),
        ),
        child: padding == null ? child : Padding(padding: padding!, child: child),
      ),
    );

    content = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: content,
    );
    content = circle
        ? ClipOval(child: content)
        : ClipRRect(borderRadius: borderRadius, child: content);

    if (!shadow) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: content,
    );
  }
}

/// 选中态配色：淡底 + 主色描边 + 主色文字，不整块填充主色。
class SelectedStyle {
  const SelectedStyle({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color foreground;

  static SelectedStyle of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (theme.brightness == Brightness.dark) {
      return SelectedStyle(
        background: const Color(0xFFE0A385).withValues(alpha: 0.13),
        border: const Color(0xFFE0A385).withValues(alpha: 0.55),
        foreground: scheme.primary,
      );
    }
    return SelectedStyle(
      background: const Color(0xFFFBF1EB).withValues(alpha: 0.9),
      border: const Color(0xFFC97B58),
      foreground: scheme.primary,
    );
  }
}

/// 玻璃圆形按钮外壳，里面放 IconButton 之类。
class GlassCircle extends StatelessWidget {
  const GlassCircle({super.key, required this.child, this.size = 44});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Glass(circle: true, child: Center(child: child)),
      );
}
