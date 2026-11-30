import 'package:material_ui/material_ui.dart';

import '../l10n/lang.dart';

/// 纠错反馈的类型。[code] 与数据库 `reports.kind` 的取值对应。
enum ReportKind {
  price('price', '价格变了', 'Price changed'),
  hours('hours', '营业时间不对', 'Wrong hours'),
  deal('deal', '折扣失效', 'Deal ended'),
  closed('closed', '店关门了', 'Closed down'),
  other('other', '其他', 'Other');

  const ReportKind(this.code, this._zh, this._en);

  final String code;
  final String _zh;
  final String _en;

  String get label => tr(_zh, _en);
}

/// 用户提交的一条纠错反馈。
@immutable
class ReportDraft {
  const ReportDraft({
    required this.restaurantId,
    required this.kind,
    required this.message,
    this.contact,
  });

  final String restaurantId;
  final ReportKind kind;
  final String message;
  final String? contact;

  Map<String, dynamic> toJson() => {
        'restaurant_id': restaurantId,
        'kind': kind.code,
        'message': message,
        if (contact != null) 'contact': contact,
      };
}
