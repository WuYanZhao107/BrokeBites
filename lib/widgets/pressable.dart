import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// 通用可点击容器，统一处理微交互：
///
/// - hover：轻微放大 + 浅色高亮层
/// - 按下：缩小回弹
/// - 键盘聚焦：主色描边（Tab 导航可见），Enter / 空格触发
///
/// 动画只用 transform（scale）和 opacity，避免触发重排，保证 60fps。
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = Radii.lg,
    this.hoverScale = 1.015,
    this.pressScale = 0.97,
    this.showHoverOverlay = true,
    this.semanticLabel,
    this.selected,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final double hoverScale;
  final double pressScale;
  final bool showHoverOverlay;
  final String? semanticLabel;
  final bool? selected;
  final String? tooltip;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(widget.borderRadius);
    final scale = !_enabled
        ? 1.0
        : _pressed
            ? widget.pressScale
            : _hovered
                ? widget.hoverScale
                : 1.0;

    Widget result = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: scale,
          duration: Motion.fast,
          curve: Motion.curve,
          child: Stack(
            children: [
              widget.child,
              if (widget.showHoverOverlay)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _hovered || _pressed ? 1 : 0,
                      duration: Motion.fast,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.onSurface.withValues(alpha: 0.04),
                          borderRadius: radius,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _focused ? 1 : 0,
                    duration: Motion.fast,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(color: scheme.primary, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      result = Tooltip(message: widget.tooltip, child: result);
    }

    return Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: result,
    );
  }
}
