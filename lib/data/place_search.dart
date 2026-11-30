import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' show LatLng;

import '../config.dart';
import '../models/place.dart';
import 'app_exception.dart';
import '../l10n/lang.dart';

/// 按店名搜索墨尔本的地点（Photon / OpenStreetMap）。
class PlaceSearch {
  PlaceSearch({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 8);

  /// 大墨尔本地区：minLon,minLat,maxLon,maxLat（与数据库坐标校验一致）。
  static const String _bbox = '144.5,-38.2,145.5,-37.5';

  /// 搜索 [query]，[near] 附近的结果优先。最多返回 [limit] 条。
  Future<List<PlaceResult>> search(
    String query, {
    LatLng? near,
    int limit = 6,
  }) async {
    final q = query.trim();
    if (q.length < 2) return const [];

    final centre = near ?? const LatLng(AppConfig.fallbackLat, AppConfig.fallbackLng);
    final uri = Uri.parse(AppConfig.placeSearchUrl).replace(queryParameters: {
      'q': q,
      'lang': 'en',
      // 多要几条，过滤掉街道、行政区后还能剩够
      'limit': '${limit * 2}',
      'lat': centre.latitude.toStringAsFixed(5),
      'lon': centre.longitude.toStringAsFixed(5),
      'bbox': _bbox,
    });

    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw AppException(tr('搜索超时了，可以再试一次或手动填写', 'Search timed out. Try again or enter the address manually'));
    } on http.ClientException {
      throw AppException(tr('搜索服务连不上，可以手动填写地址', 'Search is unavailable. You can enter the address manually'));
    }
    if (response.statusCode != 200) {
      throw AppException(tr('搜索失败（${response.statusCode}），可以手动填写地址', 'Search failed (${response.statusCode}). You can enter the address manually'));
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final features = body is Map<String, dynamic> ? body['features'] : null;
    if (features is! List) return const [];

    final seen = <String>{};
    return [
      for (final f in features)
        if (f is Map<String, dynamic>)
          if (PlaceResult.fromPhoton(f) case final place?)
            if (seen.add('${place.name}|${place.address}')) place,
    ].take(limit).toList(growable: false);
  }
}
