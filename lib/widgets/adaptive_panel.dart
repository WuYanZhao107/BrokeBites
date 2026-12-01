import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'common.dart';
import 'glass.dart';

/// 自适应弹出面板：手机上是底部面板，平板和桌面上是居中对话框。
///
/// [builder] 返回的内容需要自己处理滚动（高度受限）。
Future<T?> showAdaptivePanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final size = MediaQuery.sizeOf(context);
  if (ScreenSize.fromWidth(size.width) == ScreenSize.mobile) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.85),
        child: GlassSheet(child: builder(context)),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(Space.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 460,
            maxHeight: size.height * 0.85,
          ),
          child: Glass(
            level: GlassLevel.strong,
            borderRadius: BorderRadius.circular(26),
            child: Material(type: MaterialType.transparency, child: builder(context)),
          ),
        ),
      );
    },
  );
}

/// 底部弹出面板的玻璃外壳：顶部圆角 28 + 拖动条。
class GlassSheet extends StatelessWidget {
  const GlassSheet({super.key, required this.child, this.expand = false});

  final Widget child;

  /// 内容需要撑满（例如可拖动的详情面板）时设为 true。
  final bool expand;

  @override
  Widget build(BuildContext context) => Glass(
        level: GlassLevel.strong,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Grabber(),
              if (expand) Expanded(child: child) else Flexible(child: child),
            ],
          ),
        ),
      );
}
