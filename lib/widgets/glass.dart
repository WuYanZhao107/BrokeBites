import 'dart:ui' show ColorFilter, ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// 液态玻璃，数值和设计稿（Main / Desktop / Dark 画板）一致：
///
/// - 背景：模糊 22px（strong 30px）+ 饱和度 180%，地图颜色透过来更鲜亮
/// - 填充：160° 渐变的半透明白（亮色）/ 暖炭（暗色）
/// - 边缘：1px 白描边 + 顶部内高光 + 底部弱高光，让玻璃有厚度
/// - 阴影只画在玻璃外面，不会透过半透明的玻璃把底下弄脏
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

  /// 设计稿里的 tint：普通 0.34，强 0.52。
  double get _tint => switch (level) {
        GlassLevel.light => 0.24,
        GlassLevel.regular => 0.34,
        GlassLevel.strong => 0.52,
      };

  double get _blur => level == GlassLevel.strong ? 30 : 22;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final t = _tint;
    final colors = dark
        ? [
            const Color(0xFF443C36).withValues(alpha: 0.30 + t * 0.55),
            const Color(0xFF1C1917).withValues(alpha: 0.28 + t * 0.55),
          ]
        : [
            Colors.white.withValues(alpha: t + 0.12),
            Colors.white.withValues(alpha: t),
          ];
    final radius = circle
        ? BorderRadius.circular(Radii.pill)
        : borderRadius;

    Widget content = CustomPaint(
      foregroundPainter: _RimPainter(radius: radius, dark: dark),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            // CSS 160deg ≈ 从上偏左到下偏右
            begin: const Alignment(-0.35, -1),
            end: const Alignment(0.35, 1),
            colors: colors,
          ),
        ),
        child: padding == null ? child : Padding(padding: padding!, child: child),
      ),
    );

    content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.compose(
          outer: _saturate180,
          inner: ImageFilter.blur(
            sigmaX: _blur / 2,
            sigmaY: _blur / 2,
            tileMode: TileMode.mirror,
          ),
        ),
        child: content,
      ),
    );

    if (!shadow) return content;
    return CustomPaint(
      painter: _OuterShadowPainter(
        radius: radius,
        color: dark
            ? Colors.black.withValues(alpha: 0.38)
            : const Color(0xFF0F172A).withValues(alpha: 0.16),
        blur: dark ? 32 : 28,
        dy: dark ? 12 : 8,
      ),
      child: content,
    );
  }
}

/// CSS saturate(180%) 的颜色矩阵。
const ColorFilter _saturate180 = ColorFilter.matrix(<double>[
  1.5704, -0.5152, -0.0552, 0, 0, //
  -0.1296, 1.0848, 0.0448, 0, 0, //
  -0.1296, -0.5152, 1.6448, 0, 0, //
  0, 0, 0, 1, 0, //
]);

/// 玻璃边缘：1px 描边 + 顶部内高光 + 底部弱高光（对应 CSS 的 inset box-shadow）。
class _RimPainter extends CustomPainter {
  const _RimPainter({required this.radius, required this.dark});

  final BorderRadius radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);

    // 描边
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = dark
            ? const Color(0xFFFFF0E6).withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.6),
    );

    // 内高光：上沿亮、下沿弱亮（暗色下沿是一条暗线）
    final top = dark
        ? const Color(0xFFFFF0E6).withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.85);
    final bottom = dark
        ? Colors.black.withValues(alpha: 0.25)
        : Colors.white.withValues(alpha: 0.25);
    canvas.save();
    canvas.clipRRect(rrect);
    final inner = rrect.deflate(1);
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(inner)
      ..addRRect(inner.shift(const Offset(0, 1.5)));
    canvas.drawPath(ring, Paint()..color = top);
    final ringBottom = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(inner)
      ..addRRect(inner.shift(const Offset(0, -1.5)));
    canvas.drawPath(ringBottom, Paint()..color = bottom);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.dark != dark;
}

/// 只画在形状外面的阴影。
class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter({
    required this.radius,
    required this.color,
    required this.blur,
    required this.dy,
  });

  final BorderRadius radius;
  final Color color;
  final double blur;
  final double dy;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = radius.toRRect(Offset.zero & size);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(blur * 2 + dy))
      ..addRRect(rrect);
    canvas.save();
    canvas.clipPath(outside);
    canvas.drawRRect(
      rrect.shift(Offset(0, dy)),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter old) =>
      old.radius != radius || old.color != color;
}

/// 玻璃面板里面的小块（卡片、搜索框、筛选按钮）：
/// 亮色 = 55% 白 + 白描边 + 顶部高光；暗色 = 9% 暖白。
class GlassTile {
  const GlassTile._();

  static BoxDecoration decoration(
    BuildContext context, {
    double radius = 20,
    bool shadow = true,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: dark
          ? const Color(0xFFFFF0E6).withValues(alpha: 0.07)
          : Colors.white.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark
            ? const Color(0xFFFFF0E6).withValues(alpha: 0.09)
            : Colors.white.withValues(alpha: 0.8),
      ),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: dark
                    ? Colors.black.withValues(alpha: 0.22)
                    : const Color(0xFF0F172A).withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ]
          : null,
    );
  }

  /// 分段控件的凹槽底色。
  static Color track(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFFFF0E6).withValues(alpha: 0.06)
          : const Color(0xFF0F172A).withValues(alpha: 0.06);

  /// 分段控件选中块。
  static Color thumb(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFFFF0E6).withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.9);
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
      background: const Color(0xFFFBF1EB).withValues(alpha: 0.85),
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
