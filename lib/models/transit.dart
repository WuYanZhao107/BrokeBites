import 'package:material_ui/material_ui.dart';

import '../l10n/lang.dart';

/// PTV 的 route_type。
enum TransitMode {
  train(0, '火车', 'Train', Icons.train),
  tram(1, '电车', 'Tram', Icons.tram),
  bus(2, '巴士', 'Bus', Icons.directions_bus),
  vline(3, 'V/Line', 'V/Line', Icons.directions_railway),
  nightBus(4, '夜班巴士', 'Night bus', Icons.nightlight_round);

  const TransitMode(this.id, this._zh, this._en, this.icon);

  final int id;
  final String _zh;
  final String _en;

  String get label => tr(_zh, _en);
  final IconData icon;

  static TransitMode fromId(Object? id) => TransitMode.values.firstWhere(
        (m) => m.id == id,
        orElse: () => TransitMode.bus,
      );
}

/// 一班车。
@immutable
class TransitDeparture {
  const TransitDeparture({
    required this.route,
    required this.direction,
    required this.departsAt,
    required this.isRealtime,
    this.platform,
  });

  /// 线路号，比如 "86" 或 "Craigieburn"。
  final String route;

  /// 开往方向。
  final String direction;
  final DateTime departsAt;

  /// true 表示是实时预测，false 表示是时刻表时间。
  final bool isRealtime;
  final String? platform;

  /// 距离发车还有几分钟（向下取整，最小为 0）。
  int minutesFrom(DateTime now) {
    final diff = departsAt.difference(now).inSeconds;
    return diff <= 0 ? 0 : diff ~/ 60;
  }

  factory TransitDeparture.fromJson(Map<String, dynamic> json) {
    return TransitDeparture(
      route: json['route'] as String? ?? '',
      direction: json['direction'] as String? ?? '',
      departsAt: DateTime.parse(json['departsAt'] as String).toLocal(),
      isRealtime: json['realtime'] == true,
      platform: json['platform'] as String?,
    );
  }
}

/// 一个站点及其接下来几班车。
@immutable
class TransitStop {
  const TransitStop({
    required this.stopId,
    required this.name,
    required this.mode,
    required this.distanceMeters,
    required this.departures,
  });

  final int stopId;
  final String name;
  final TransitMode mode;
  final double distanceMeters;
  final List<TransitDeparture> departures;

  factory TransitStop.fromJson(Map<String, dynamic> json) {
    final departures = (json['departures'] as List<dynamic>? ?? const [])
        .map((e) => TransitDeparture.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return TransitStop(
      stopId: (json['stopId'] as num).toInt(),
      name: json['name'] as String? ?? '',
      mode: TransitMode.fromId(json['routeType']),
      distanceMeters: (json['distanceMeters'] as num? ?? 0).toDouble(),
      departures: departures,
    );
  }
}
