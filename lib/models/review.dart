import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../l10n/lang.dart';

/// 一家店的平均分与点评数，对应视图 `restaurant_ratings`。
@immutable
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  final double average;
  final int count;

  factory RatingSummary.fromJson(Map<String, dynamic> json) => RatingSummary(
        average: _toDouble(json['avg_rating']),
        count: (json['review_count'] as num? ?? 0).toInt(),
      );
}

/// 一条点评。
@immutable
class Review {
  const Review({
    required this.id,
    required this.rating,
    required this.comment,
    required this.nickname,
    required this.photoPaths,
    required this.createdAt,
  });

  final String id;

  /// 1–5 星。
  final int rating;
  final String comment;
  final String nickname;

  /// Storage 里的对象路径，用 [photoUrl] 转成可访问的地址。
  final List<String> photoPaths;
  final DateTime createdAt;

  List<String> get photoUrls => photoPaths.map(photoUrl).toList(growable: false);

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'].toString(),
        rating: (json['rating'] as num).toInt(),
        comment: json['comment'] as String? ?? '',
        nickname: json['nickname'] as String? ?? tr('匿名穷鬼', 'Anonymous foodie'),
        photoPaths: (json['photo_paths'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(growable: false),
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}

/// 点评照片的公开访问地址。
String photoUrl(String path) =>
    '${AppConfig.supabaseUrl}/storage/v1/object/public/review-photos/$path';

/// 菜单里的一道菜。（不叫 MenuItem，避免和 Flutter 自带的同名类冲突）
@immutable
class Dish {
  const Dish({
    required this.id,
    required this.name,
    this.price,
    this.isSignature = false,
    this.note,
  });

  final String id;
  final String name;
  final double? price;
  final bool isSignature;
  final String? note;

  factory Dish.fromJson(Map<String, dynamic> json) {
    final note = (json['note'] as String?)?.trim();
    return Dish(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      price: json['price'] == null ? null : _toDouble(json['price']),
      isSignature: json['is_signature'] == true,
      note: note == null || note.isEmpty ? null : note,
    );
  }
}

/// 选好、待上传的一张照片。
@immutable
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.mimeType});

  final Uint8List bytes;

  /// image/jpeg、image/png 或 image/webp。
  final String mimeType;

  String get extension => switch (mimeType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
}

/// 待提交的点评。
@immutable
class ReviewDraft {
  const ReviewDraft({
    required this.restaurantId,
    required this.rating,
    required this.comment,
    this.nickname,
    this.photos = const [],
  });

  final String restaurantId;
  final int rating;
  final String comment;
  final String? nickname;
  final List<PickedPhoto> photos;

  Map<String, dynamic> toJson(List<String> photoPaths) => {
        'restaurant_id': restaurantId,
        'rating': rating,
        'comment': comment,
        'nickname': ?nickname,
        'photo_paths': photoPaths,
      };
}

/// 用户补充的一道菜（待审核）。
@immutable
class DishDraft {
  const DishDraft({
    required this.restaurantId,
    required this.name,
    required this.price,
    this.note,
    this.contact,
  });

  final String restaurantId;
  final String name;
  final double price;
  final String? note;
  final String? contact;

  Map<String, dynamic> toJson() => {
        'restaurant_id': restaurantId,
        'name': name,
        'price': price,
        'note': ?note,
        'contact': ?contact,
      };
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}
