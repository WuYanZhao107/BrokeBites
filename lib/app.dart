import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'state/app_scope.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'l10n/lang.dart';

class BrokeBitesApp extends StatefulWidget {
  const BrokeBitesApp({super.key});

  @override
  State<BrokeBitesApp> createState() => _BrokeBitesAppState();
}

class _BrokeBitesAppState extends State<BrokeBitesApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    unawaited(_state.init());
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLang>(
      valueListenable: _state.lang,
      builder: (context, lang, _) => ValueListenableBuilder<ThemeMode>(
      valueListenable: _state.themeMode,
      builder: (context, mode, _) => MaterialApp(
        // 文案在构建时按 L10n.current 取值，换语言时用新 key 重建整个界面
        key: ValueKey(lang),
        title: tr('BrokeBites · 墨尔本穷鬼地图', 'BrokeBites · Melbourne Cheap Eats'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        themeAnimationDuration: Motion.slow,
        scrollBehavior: const _AppScrollBehavior(),
        // AppScope 放在 Navigator 之上，弹窗和底部面板也能读到状态。
        builder: (context, child) => AppScope(
          state: _state,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const HomeScreen(),
      ),
      ),
    );
  }
}

/// 网页端默认只允许触摸拖动列表，这里加上鼠标和触控板，
/// 桌面浏览器里也能直接拖动横向筛选栏和列表。
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
