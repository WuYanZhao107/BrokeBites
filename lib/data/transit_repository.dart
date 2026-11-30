import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config.dart';
import '../models/transit.dart';
import 'app_exception.dart';

/// 附近站点与实时到站。
///
/// 前端不直接调用 PTV：PTV 要求用密钥给每个请求签名，密钥不能放在网页里。
/// 请求经由 Supabase Edge Function `ptv-departures` 代理并缓存 30 秒。
class TransitRepository {
  TransitRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<TransitStop>> nearby(LatLng at) async {
    if (!AppConfig.hasSupabase) throw const TransitUnavailableException();

    final uri = Uri.parse('${AppConfig.supabaseUrl}/functions/v1/ptv-departures')
        .replace(queryParameters: {
      'lat': at.latitude.toStringAsFixed(5),
      'lng': at.longitude.toStringAsFixed(5),
    });

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'apikey': AppConfig.supabaseKey})
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AppException('到站信息加载超时了');
    } on http.ClientException {
      throw const AppException('连不上公交服务，稍后再试');
    }

    // Edge Function 在没有配置 PTV 密钥时返回 503；函数未部署时返回 404。
    if (response.statusCode == 503 || response.statusCode == 404) {
      throw const TransitUnavailableException();
    }
    if (response.statusCode != 200) {
      throw AppException('到站信息加载失败（${response.statusCode}）');
    }

    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (body['stops'] as List<dynamic>? ?? const [])
        .map((e) => TransitStop.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }
}
