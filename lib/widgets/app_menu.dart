import 'package:material_ui/material_ui.dart';

import 'adaptive_panel.dart';
import 'feedback_form.dart';
import 'submit_restaurant_form.dart';

/// 打开"推荐一家店"表单。
Future<void> openSubmitRestaurant(BuildContext context) =>
    showAdaptivePanel<void>(
      context,
      builder: (_) => const SubmitRestaurantForm(),
    );

/// 打开"意见反馈"表单。
Future<void> openFeedback(BuildContext context) => showAdaptivePanel<void>(
      context,
      builder: (_) => const FeedbackForm(),
    );

/// 顶栏 / 侧栏右上角的"更多"菜单：推荐新店、意见反馈。
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.add_location_alt_outlined),
          onPressed: () => openSubmitRestaurant(context),
          child: const Text('推荐一家店'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.feedback_outlined),
          onPressed: () => openFeedback(context),
          child: const Text('意见反馈'),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: '更多',
        icon: const Icon(Icons.more_horiz),
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
