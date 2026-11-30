import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/report.dart';
import '../models/review.dart';
import '../models/restaurant.dart';
import '../models/submission.dart';
import 'app_exception.dart';
import 'demo_restaurants.dart';
import '../l10n/lang.dart';

/// 店铺数据来源。
///
/// 直接调用 Supabase 的 REST 接口（PostgREST），不引入 supabase SDK，
/// 网页包体更小。没有配置 Supabase 时返回内置示例数据。
class RestaurantRepository {
  RestaurantRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 12);

  bool get usesDemoData => !AppConfig.hasSupabase;

  Map<String, String> get _headers => {
        'apikey': AppConfig.supabaseKey,
        'Accept': 'application/json',
      };

  Future<List<Restaurant>> fetchAll() async {
    if (usesDemoData) return demoRestaurants;

    final uri = Uri.parse('${AppConfig.supabaseUrl}/rest/v1/restaurants')
        .replace(queryParameters: {
      'select': '*',
      'order': 'price_per_person.asc',
    });

    final http.Response response;
    try {
      response = await _client.get(uri, headers: _headers).timeout(_timeout);
    } on TimeoutException {
      throw AppException(tr('加载超时了，检查一下网络再试', 'Loading timed out. Check your connection and try again'));
    } on http.ClientException {
      throw AppException(tr('连不上服务器，检查一下网络再试', 'Cannot reach the server. Check your connection and try again'));
    }

    if (response.statusCode != 200) {
      throw AppException(tr('店铺加载失败（${response.statusCode}）', 'Failed to load places (${response.statusCode})'));
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return body
        .map((e) => Restaurant.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // 评分、菜单、点评
  // ---------------------------------------------------------------------------

  /// 所有店的平均分（只统计可见点评）。失败时返回空表，不影响主列表。
  Future<Map<String, RatingSummary>> fetchRatings() async {
    if (usesDemoData) return const {};
    final rows = await _getList('restaurant_ratings', {'select': '*'});
    return {
      for (final row in rows)
        row['restaurant_id'].toString(): RatingSummary.fromJson(row),
    };
  }

  /// 一家店的菜单：招牌菜在前。
  Future<List<Dish>> fetchMenu(String restaurantId) async {
    if (usesDemoData) return const [];
    final rows = await _getList('menu_items', {
      'select': 'id,name,price,is_signature,note',
      'restaurant_id': 'eq.$restaurantId',
      'order': 'is_signature.desc,sort_order.asc,name.asc',
    });
    return rows.map(Dish.fromJson).toList(growable: false);
  }

  /// 一家店最近的点评。
  Future<List<Review>> fetchReviews(String restaurantId, {int limit = 30}) async {
    if (usesDemoData) return const [];
    final rows = await _getList('reviews', {
      'select': 'id,rating,comment,nickname,photo_paths,created_at',
      'restaurant_id': 'eq.$restaurantId',
      'order': 'created_at.desc',
      'limit': '$limit',
    });
    return rows.map(Review.fromJson).toList(growable: false);
  }

  /// 发点评：先并行上传照片，再写入点评。
  /// [onProgress] 回报已上传的照片张数。
  Future<void> submitReview(
    ReviewDraft draft, {
    void Function(int uploaded)? onProgress,
  }) async {
    if (usesDemoData) {
      throw AppException(tr('还没连接数据库，现在发不了点评（演示模式）', 'Reviews are unavailable in demo mode'));
    }
    // 照片同时上传，而不是一张接一张
    var uploaded = 0;
    final paths = await Future.wait(
      draft.photos.map((photo) async {
        final path = await _uploadPhoto(photo);
        onProgress?.call(++uploaded);
        return path;
      }),
    );
    await _insert('reviews', draft.toJson(paths));
  }

  /// 补充一道菜（进入待审核）。
  Future<void> submitDish(DishDraft draft) => _insert('menu_item_submissions', draft.toJson());

  Future<String> _uploadPhoto(PickedPhoto photo) async {
    final path = 'reviews/${_uuidV4()}.${photo.extension}';
    final uri = Uri.parse(
      '${AppConfig.supabaseUrl}/storage/v1/object/review-photos/$path',
    );
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'apikey': AppConfig.supabaseKey,
              'Content-Type': photo.mimeType,
              'x-upsert': 'false',
            },
            body: photo.bytes,
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw AppException(tr('照片上传超时了，换小一点的图片或稍后再试', 'Photo upload timed out. Try a smaller photo or try again later'));
    } on http.ClientException {
      throw AppException(tr('照片上传失败，检查一下网络', 'Photo upload failed. Check your connection'));
    }
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AppException(tr('照片上传失败（${response.statusCode}）', 'Photo upload failed (${response.statusCode})'));
    }
    return path;
  }

  Future<List<Map<String, dynamic>>> _getList(
    String table,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('${AppConfig.supabaseUrl}/rest/v1/$table')
        .replace(queryParameters: query);
    final http.Response response;
    try {
      response = await _client.get(uri, headers: _headers).timeout(_timeout);
    } on TimeoutException {
      throw AppException(tr('加载超时了，检查一下网络再试', 'Loading timed out. Check your connection and try again'));
    } on http.ClientException {
      throw AppException(tr('连不上服务器，检查一下网络再试', 'Cannot reach the server. Check your connection and try again'));
    }
    if (response.statusCode != 200) {
      throw AppException(tr('加载失败（${response.statusCode}）', 'Failed to load (${response.statusCode})'));
    }
    return (jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  /// 随机 UUID v4，用作照片文件名。
  static String _uuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// 提交某家店的纠错反馈。
  Future<void> submitReport(ReportDraft draft) =>
      _insert('reports', draft.toJson());

  /// 提交用户推荐的新店（进入待审核）。
  Future<void> submitRestaurant(RestaurantSubmission submission) =>
      _insert('restaurant_submissions', submission.toJson());

  /// 提交意见反馈。
  Future<void> submitFeedback(FeedbackDraft feedback) =>
      _insert('feedback', feedback.toJson());

  /// 写入一行数据。这几张表只开放了 insert 权限，前端读不到别人提交的内容。
  Future<void> _insert(String table, Map<String, dynamic> body) async {
    if (usesDemoData) {
      throw AppException(tr('还没连接数据库，现在提交不了（演示模式）', 'Submissions are unavailable in demo mode'));
    }

    final uri = Uri.parse('${AppConfig.supabaseUrl}/rest/v1/$table');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              ..._headers,
              'Content-Type': 'application/json',
              'Prefer': 'return=minimal',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw AppException(tr('提交超时了，稍后再试', 'Submission timed out. Please try again later'));
    } on http.ClientException {
      throw AppException(tr('连不上服务器，稍后再试', 'Cannot reach the server. Please try again later'));
    }

    if (response.statusCode != 201 && response.statusCode != 204) {
      throw AppException(tr('提交失败（${response.statusCode}），稍后再试', 'Submission failed (${response.statusCode}). Please try again later'));
    }
  }
}
