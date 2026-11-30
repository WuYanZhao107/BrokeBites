import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import 'restaurant.dart';

/// 地点搜索的一条结果：推荐新店时，用户输入店名后从这里选，
/// 地址、坐标、区域就自动填好了。
@immutable
class PlaceResult {
  const PlaceResult({
    required this.name,
    required this.address,
    required this.area,
    required this.location,
  });

  final String name;

  /// 给人看的地址，比如 "200 Rosamond Rd, Maribyrnong VIC 3032"。
  final String address;

  /// 所在区域，规则见 [areaFor]。
  final String area;
  final LatLng location;

  /// 数据库允许的坐标范围（大墨尔本地区）。
  static bool inMelbourne(LatLng p) =>
      p.latitude > -38.2 &&
      p.latitude < -37.5 &&
      p.longitude > 144.5 &&
      p.longitude < 145.5;

  /// 地点类型是街道、行政区等（不是具体某个店）的结果不要。
  static const Set<String> _skipKeys = {'place', 'boundary', 'highway', 'railway'};

  /// 解析 Photon（GeocodeJSON）返回的一条 feature；不是具体地点时返回 null。
  static PlaceResult? fromPhoton(Map<String, dynamic> feature) {
    final props = feature['properties'];
    final geometry = feature['geometry'];
    if (props is! Map<String, dynamic> || geometry is! Map<String, dynamic>) {
      return null;
    }
    final coords = geometry['coordinates'];
    final name = _str(props['name']);
    if (coords is! List || coords.length < 2 || name == null) return null;
    if (_skipKeys.contains(props['osm_key'])) return null;

    final location = LatLng(
      (coords[1] as num).toDouble(),
      (coords[0] as num).toDouble(),
    );
    if (!inMelbourne(location)) return null;

    final postcode = _str(props['postcode']);
    final suburbs = [
      _str(props['district']),
      _str(props['locality']),
      _str(props['city']),
    ];
    final street = [_str(props['housenumber']), _str(props['street'])]
        .whereType<String>()
        .join(' ');
    final suburb = suburbs.whereType<String>().firstOrNull;
    final tail = [suburb, 'VIC', postcode].whereType<String>().join(' ');

    return PlaceResult(
      name: name,
      address: [if (street.isNotEmpty) street, tail].join(', '),
      area: areaFor(postcode: postcode, suburbs: suburbs),
      location: location,
    );
  }

  /// 根据邮编和 suburb 判断区域：3000 → CBD，3053 → Carlton，
  /// 其余取最具体的 suburb 名字（跳过 "City of ..." 这类行政区名）。
  static String areaFor({String? postcode, required List<String?> suburbs}) {
    if (postcode == '3000') return Areas.cbd;
    if (postcode == '3053') return Areas.carlton;
    for (final s in suburbs) {
      if (s == null || s.startsWith('City of ')) continue;
      if (s == 'Melbourne') return Areas.cbd;
      return s;
    }
    return Areas.cbd;
  }

  static String? _str(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
