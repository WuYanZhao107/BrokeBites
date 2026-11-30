import 'package:material_ui/material_ui.dart';

/// 设计 tokens：间距、圆角、断点、动效。
///
/// 所有布局尺寸都走 4pt 栅格，避免各处出现零散的魔法数字。
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}

/// 响应式断点：手机 < 768 ≤ 平板 < 1280 ≤ 桌面。
abstract final class Breakpoints {
  static const double tablet = 768;
  static const double desktop = 1280;
}

enum ScreenSize {
  mobile,
  tablet,
  desktop;

  static ScreenSize fromWidth(double width) {
    if (width >= Breakpoints.desktop) return ScreenSize.desktop;
    if (width >= Breakpoints.tablet) return ScreenSize.tablet;
    return ScreenSize.mobile;
  }
}

/// 动效时长与曲线。微交互只动 transform / opacity，保证 60fps。
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 320);
  static const Curve curve = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;
}

/// 浮层阴影：亮色模式更轻，暗色模式加深以区分层级。
abstract final class Shadows {
  static List<BoxShadow> floating(Brightness brightness) => [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: brightness == Brightness.dark ? 0.45 : 0.10,
          ),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> subtle(Brightness brightness) => [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: brightness == Brightness.dark ? 0.35 : 0.08,
          ),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
}
