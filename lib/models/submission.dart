import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../l10n/lang.dart';
import 'restaurant.dart';

/// 用户推荐的新店。提交后进入待审核状态，审核通过才会出现在地图上。
/// 字段与 `restaurant_submissions` 表对应。
@immutable
class RestaurantSubmission {
  const RestaurantSubmission({
    required this.name,
    required this.pricePerPerson,
    required this.cuisine,
    required this.area,
    required this.address,
    this.location,
    this.deal,
    this.studentDeal,
    this.openingHoursText,
    this.openingHoursJson,
    this.notes,
    this.contact,
  });

  final String name;
  final double pricePerPerson;
  final Cuisine cuisine;
  /// 所在区域（suburb），见 [Areas]。
  final String area;
  final String address;
  final LatLng? location;
  final String? deal;
  final String? studentDeal;
  final String? openingHoursText;

  /// 格式同 [OpeningHours.fromJson] 的输入。
  final Map<String, List<List<String>>>? openingHoursJson;
  final String? notes;
  final String? contact;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price_per_person': pricePerPerson,
        'cuisine': cuisine.code,
        'area': area,
        'address': address,
        if (location != null) 'lat': location!.latitude,
        if (location != null) 'lng': location!.longitude,
        'deal': ?deal,
        'student_deal': ?studentDeal,
        'opening_hours_text': ?openingHoursText,
        'opening_hours': ?openingHoursJson,
        'notes': ?notes,
        'contact': ?contact,
      };
}

/// 意见反馈的类型。[code] 与 `feedback.kind` 对应。
enum FeedbackKind {
  idea('idea', '功能建议', 'Idea', Icons.lightbulb_outline),
  bug('bug', '遇到问题', 'Problem', Icons.bug_report_outlined),
  data('data', '数据不准', 'Wrong data', Icons.fact_check_outlined),
  other('other', '其他', 'Other', Icons.chat_bubble_outline);

  const FeedbackKind(this.code, this._zh, this._en, this.icon);

  final String code;
  final String _zh;
  final String _en;

  String get label => tr(_zh, _en);
  final IconData icon;
}

/// 一条意见反馈。
@immutable
class FeedbackDraft {
  const FeedbackDraft({
    required this.kind,
    required this.message,
    this.contact,
    this.context = const {},
  });

  final FeedbackKind kind;
  final String message;
  final String? contact;

  /// 屏幕宽度、主题等环境信息，方便排查界面问题。
  final Map<String, Object?> context;

  Map<String, dynamic> toJson() => {
        'kind': kind.code,
        'message': message,
        'contact': ?contact,
        'context': context,
      };
}
