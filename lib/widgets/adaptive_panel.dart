import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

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
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.85),
        child: builder(context),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return Dialog(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(Space.xxl),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 460,
            maxHeight: size.height * 0.85,
          ),
          child: builder(context),
        ),
      );
    },
  );
}
