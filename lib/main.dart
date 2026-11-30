import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// BrokeBites：墨尔本 CBD + Carlton 便宜吃饭地图。
///
/// 本地运行：
///   flutter run -d chrome                                   （示例数据）
///   flutter run -d chrome --dart-define-from-file=env.json  （连接 Supabase）
void main() {
  runApp(const BrokeBitesApp());
}
