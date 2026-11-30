import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../state/app_scope.dart';

import 'adaptive_panel.dart';
import 'feedback_form.dart';
import 'submit_restaurant_form.dart';
import '../l10n/lang.dart';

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

/// 打开 GitHub 项目页。
Future<void> openGithub() async {
  await launchUrl(
    Uri.parse(AppConfig.githubUrl),
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}

/// 顶栏 / 侧栏右上角的"更多"菜单：推荐新店、意见反馈、切换语言、GitHub。
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.add_location_alt_outlined),
          onPressed: () => openSubmitRestaurant(context),
          child: Text(tr('推荐一家店', 'Suggest a place')),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.feedback_outlined),
          onPressed: () => openFeedback(context),
          child: Text(tr('意见反馈', 'Send feedback')),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(Icons.translate),
          onPressed: AppScope.read(context).toggleLang,
          // 显示要切换到的语言
          child: Text(tr('English', '中文')),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.star_border),
          onPressed: () => unawaited(openGithub()),
          child: Text(tr('去 GitHub 点个 Star 支持一下', 'Star us on GitHub')),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: tr('更多', 'More'),
        icon: const Icon(Icons.more_horiz),
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
