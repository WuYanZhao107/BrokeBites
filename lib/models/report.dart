import 'package:material_ui/material_ui.dart';

/// 纠错反馈的类型。[code] 与数据库 `reports.kind` 的取值对应。
enum ReportKind {
  price('price', '价格变了'),
  hours('hours', '营业时间不对'),
  deal('deal', '折扣失效'),
  closed('closed', '店关门了'),
  other('other', '其他');

  const ReportKind(this.code, this.label);

  final String code;
  final String label;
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
