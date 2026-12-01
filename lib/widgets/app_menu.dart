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

/// 顶栏 / 侧栏右上角的"更多"菜单：推荐新店、意见反馈、GitHub。
class AppMenuButton extends StatelessWidget {
  const AppMenuButton({super.key, this.includeTheme = false});

  /// 手机顶栏没有单独的主题按钮，放到菜单里。
  final bool includeTheme;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final (themeIcon, themeLabel) = switch (state.themeMode.value) {
      ThemeMode.system => (Icons.brightness_auto_outlined, tr('主题：跟随系统', 'Theme: system')),
      ThemeMode.light => (Icons.light_mode_outlined, tr('主题：亮色', 'Theme: light')),
      ThemeMode.dark => (Icons.dark_mode_outlined, tr('主题：暗色', 'Theme: dark')),
    };
    return MenuAnchor(
      menuChildren: [
        if (includeTheme) ...[
          MenuItemButton(
            leadingIcon: Icon(themeIcon),
            onPressed: state.cycleThemeMode,
            child: Text(themeLabel),
          ),
          const Divider(height: 1),
        ],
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
