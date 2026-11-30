import 'package:brokebites/models/opening_hours.dart';
import 'package:brokebites/theme/app_theme.dart';
import 'package:brokebites/widgets/common.dart';
import 'package:brokebites/widgets/filter_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('FilterPill 点击触发回调', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(FilterPill(label: '有折扣', onTap: () => taps++)),
    );

    await tester.tap(find.text('有折扣'));
    await tester.pumpAndSettle();

    expect(taps, 1);
  });

  testWidgets('OpenStatusTag 在亮色和暗色主题下都能渲染', (tester) async {
    const status = OpenStatus(OpenState.closingSoon, minutesLeft: 20);

    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        _wrap(const OpenStatusTag(status: status), theme: theme),
      );
      expect(find.text('20 分钟后打烊'), findsOneWidget);
    }
  });
}
