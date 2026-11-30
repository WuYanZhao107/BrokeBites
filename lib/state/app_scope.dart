import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

/// 把 [AppState] 注入到组件树。
///
/// 放在 `MaterialApp.builder` 里，弹窗、底部面板等新路由也能拿到。
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// 读取并订阅状态变化（用在 build 里）。
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 不在组件树中');
    return scope!.notifier!;
  }

  /// 只读取、不订阅（用在事件回调里）。
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 不在组件树中');
    return scope!.notifier!;
  }
}
