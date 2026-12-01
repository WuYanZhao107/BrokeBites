import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import 'glass.dart';
import 'pressable.dart';
import '../l10n/lang.dart';

/// 地图右侧的圆形按钮组：放大、缩小、定位、附近公交。
class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onLocate,
    required this.onTransit,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onLocate;
  final VoidCallback onTransit;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final brand = context.brand;
    final locating = state.locationStatus == LocationStatus.locating;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundIconButton(icon: Icons.add, tooltip: tr('放大', 'Zoom in'), onTap: onZoomIn),
        const SizedBox(height: Space.sm),
        RoundIconButton(icon: Icons.remove, tooltip: tr('缩小', 'Zoom out'), onTap: onZoomOut),
        const SizedBox(height: Space.md),
        RoundIconButton(
          icon: state.userLocation == null
              ? Icons.location_searching
              : Icons.my_location,
          tooltip: tr('定位到我', 'My location'),
          onTap: locating ? null : onLocate,
          busy: locating,
        ),
        const SizedBox(height: Space.sm),
        RoundIconButton(
          icon: Icons.directions_transit,
          tooltip: tr('附近公交到站', 'Nearby departures'),
          onTap: onTransit,
          foreground: brand.transit,
        ),
      ],
    );
  }
}

/// 圆形浮动按钮。
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.background,
    this.foreground,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? background;
  final Color? foreground;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = foreground ?? scheme.onSurface;

    return Pressable(
      onTap: onTap,
      tooltip: tooltip,
      semanticLabel: tooltip,
      borderRadius: Radii.pill,
      hoverScale: 1.06,
      pressScale: 0.9,
      child: SizedBox.square(
        dimension: 44,
        child: _maybeGlass(
          background,
          AnimatedSwitcher(
          duration: Motion.fast,
          child: busy
              ? Padding(
                  key: const ValueKey('busy'),
                  padding: const EdgeInsets.all(Space.md),
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              : Icon(icon, key: ValueKey(icon), size: 20, color: fg),
          ),
        ),
      ),
    );
  }

  /// 默认玻璃底；指定了 [background] 时用实色圆。
  Widget _maybeGlass(Color? background, Widget child) => background == null
      ? Glass(circle: true, child: Center(child: child))
      : DecoratedBox(
          decoration: BoxDecoration(color: background, shape: BoxShape.circle),
          child: Center(child: child),
        );
}

/// 中英文切换：按钮上显示要切换到的语言。
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final theme = Theme.of(context);
    return IconButton(
      tooltip: tr('Switch to English', '切换到中文'),
      onPressed: state.toggleLang,
      icon: SizedBox.square(
        dimension: 24,
        child: Center(
          child: Text(
            tr('EN', '中'),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// 主题切换：跟随系统 → 亮色 → 暗色。图标切换时旋转 + 淡入。
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: state.themeMode,
      builder: (context, mode, _) {
        final (icon, label) = switch (mode) {
          ThemeMode.system => (Icons.brightness_auto_outlined, tr('主题：跟随系统', 'Theme: system')),
          ThemeMode.light => (Icons.light_mode_outlined, tr('主题：亮色', 'Theme: light')),
          ThemeMode.dark => (Icons.dark_mode_outlined, tr('主题：暗色', 'Theme: dark')),
        };
        return IconButton(
          tooltip: label,
          onPressed: state.cycleThemeMode,
          icon: AnimatedSwitcher(
            duration: Motion.slow,
            transitionBuilder: (child, animation) => RotationTransition(
              turns: Tween<double>(begin: -0.25, end: 0).animate(
                CurvedAnimation(parent: animation, curve: Motion.curve),
              ),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Icon(icon, key: ValueKey(mode)),
          ),
        );
      },
    );
  }
}
