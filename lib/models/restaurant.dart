import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'opening_hours.dart';

/// 菜系。[code] 与数据库 `restaurants.cuisine` 的取值一一对应。
enum Cuisine {
  chinese('chinese', '中餐', Icons.rice_bowl),
  japanese('japanese', '日料', Icons.ramen_dining),
  korean('korean', '韩餐', Icons.soup_kitchen),
  southeastAsian('southeast_asian', '东南亚', Icons.set_meal),
  southAsian('south_asian', '印度/南亚', Icons.dinner_dining),
  middleEastern('middle_eastern', '中东', Icons.kebab_dining),
  western('western', '汉堡/西餐', Icons.lunch_dining),
  italian('italian', '披萨/意餐', Icons.local_pizza),
  cafe('cafe', '咖啡/早午餐', Icons.local_cafe),
  dessert('dessert', '甜品/饮品', Icons.icecream),
  other('other', '其他', Icons.restaurant);

  const Cuisine(this.code, this.label, this.icon);

  final String code;
  final String label;
  final IconData icon;

  static Cuisine fromCode(Object? code) => Cuisine.values.firstWhere(
        (c) => c.code == code,
        orElse: () => Cuisine.other,
      );
}

/// 区域就是店所在的 suburb（比如 "Carlton"、"Box Hill"），市中心统一叫 "CBD"。
/// 数据库里存纯文本，这里只放常用名字和排序规则。
abstract final class Areas {
  static const String cbd = 'CBD';
  static const String carlton = 'Carlton';

  /// CBD、Carlton 排最前，其余按字母顺序。
  static int compare(String a, String b) {
    int rank(String x) => switch (x) { cbd => 0, carlton => 1, _ => 2 };
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0 ? byRank : a.toLowerCase().compareTo(b.toLowerCase());
  }
}

/// 人均价格筛选档位。
enum PriceFilter {
  any('人均不限', null),
  upTo10('人均 ≤ \$10', 10),
  upTo15('人均 ≤ \$15', 15),
  upTo20('人均 ≤ \$20', 20);

  const PriceFilter(this.label, this.maxPrice);

  final String label;
  final double? maxPrice;
}

/// 距离筛选档位（以你的位置为准；没开定位时以市中心为准）。
enum DistanceFilter {
  any('距离不限', null),
  m500('500 米内', 500),
  km1('1 公里内', 1000),
  km2('2 公里内', 2000),
  km5('5 公里内', 5000);

  const DistanceFilter(this.label, this.maxMeters);

  final String label;
  final double? maxMeters;
}

/// 一家店。字段与 `supabase/migrations/0001_init.sql` 中的 `restaurants` 表对应。
@immutable
class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.pricePerPerson,
    required this.cuisine,
    required this.area,
    required this.location,
    this.deal,
    this.dealHours,
    this.studentDeal,
    this.openingHoursText,
    this.openingHours,
    this.address,
    this.freeTramZone = false,
    this.googlePlaceId,
    this.verifiedAt,
    this.notes,
    this.isDemo = false,
  });

  final String id;
  final String name;

  /// 人均（澳元）。
  final double pricePerPerson;
  final Cuisine cuisine;

  /// 所在区域，见 [Areas]。
  final String area;
  final LatLng location;
  final String? deal;
  final String? dealHours;
  final String? studentDeal;

  /// 给人看的营业时间描述，比如"周一至周日 11:00–21:00"。
  final String? openingHoursText;

  /// 用来计算"营业中"的结构化营业时间。
  final OpeningHours? openingHours;
  final String? address;
  final bool freeTramZone;
  final String? googlePlaceId;
  final DateTime? verifiedAt;
  final String? notes;

  /// 内置示例数据，用于还没连接数据库时演示界面。
  final bool isDemo;

  bool get hasDeal => deal != null;
  bool get hasStudentDeal => studentDeal != null;

  OpenStatus statusAt(DateTime now) =>
      openingHours?.statusAt(now) ?? OpenStatus.unknown;

  /// 搜索用的小写拼接文本。
  String get searchText => [
        name,
        cuisine.label,
        area,
        deal,
        studentDeal,
        address,
        notes,
      ].whereType<String>().join(' ').toLowerCase();

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    final hours = json['opening_hours'];
    final verified = json['verified_at'];
    return Restaurant(
      id: json['id'].toString(),
      name: (json['name'] as String).trim(),
      pricePerPerson: _toDouble(json['price_per_person']),
      cuisine: Cuisine.fromCode(json['cuisine']),
      area: _text(json['area']) ?? Areas.cbd,
      location: LatLng(_toDouble(json['lat']), _toDouble(json['lng'])),
      deal: _text(json['deal']),
      dealHours: _text(json['deal_hours']),
      studentDeal: _text(json['student_deal']),
      openingHoursText: _text(json['opening_hours_text']),
      openingHours: hours is Map<String, dynamic>
          ? OpeningHours.fromJson(hours)
          : null,
      address: _text(json['address']),
      freeTramZone: json['free_tram_zone'] == true,
      googlePlaceId: _text(json['google_place_id']),
      verifiedAt: verified is String ? DateTime.tryParse(verified) : null,
      notes: _text(json['notes']),
    );
  }
}

/// 空字符串统一视为 null。
String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// PostgREST 的 numeric 可能以数字或字符串返回，两种都兼容。
double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}
