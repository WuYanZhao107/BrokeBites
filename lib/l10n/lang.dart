import 'dart:ui' show PlatformDispatcher;

/// 界面语言。店名、菜单、点评等用户内容保持原文，不翻译。
enum AppLang {
  zh('zh', '中文'),
  en('en', 'English');

  const AppLang(this.code, this.nativeName);

  /// 存进本地偏好里的值。
  final String code;

  /// 用这门语言写的语言名，显示在切换按钮上。
  final String nativeName;

  static AppLang? fromCode(String? code) =>
      AppLang.values.where((l) => l.code == code).firstOrNull;

  /// 系统 / 浏览器是中文就用中文，其余用英文。
  static AppLang get system =>
      PlatformDispatcher.instance.locale.languageCode == 'zh' ? zh : en;
}

/// 当前界面语言。由 AppState 在启动和切换时设置；切换后整个界面会重建。
abstract final class L10n {
  static AppLang current = AppLang.zh;

  static bool get isEn => current == AppLang.en;
}

/// 按当前语言返回中文或英文文本。
String tr(String zh, String en) => L10n.current == AppLang.en ? en : zh;
