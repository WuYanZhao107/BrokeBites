import 'package:material_ui/material_ui.dart';

/// 业务语义色：折扣、学生价、营业状态、公交、收藏。
///
/// 前景色与背景色成对出现，亮/暗两套均已校验 WCAG AA（对比度 ≥ 4.5:1）。
@immutable
class BrandColors extends ThemeExtension<BrandColors> {
  const BrandColors({
    required this.dealBg,
    required this.dealFg,
    required this.studentBg,
    required this.studentFg,
    required this.openBg,
    required this.openFg,
    required this.closedBg,
    required this.closedFg,
    required this.transit,
    required this.onTransit,
    required this.transitContainer,
    required this.onTransitContainer,
    required this.favorite,
    required this.userLocation,
  });

  final Color dealBg;
  final Color dealFg;
  final Color studentBg;
  final Color studentFg;
  final Color openBg;
  final Color openFg;
  final Color closedBg;
  final Color closedFg;
  final Color transit;
  final Color onTransit;
  final Color transitContainer;
  final Color onTransitContainer;
  final Color favorite;
  final Color userLocation;

  // 低饱和配色：语义色只用淡底 + 深一档的字色，避免和陶土主色抢视线。
  static const BrandColors light = BrandColors(
    dealBg: Color(0xFFF6ECD9),
    dealFg: Color(0xFF8A5A1C),
    studentBg: Color(0xFFE3EAF3),
    studentFg: Color(0xFF3D5A80),
    openBg: Color(0xFFE4EEDF),
    openFg: Color(0xFF3F6B3A),
    closedBg: Color(0xFFF2EFEC),
    closedFg: Color(0xFF57534E),
    transit: Color(0xFF3F6E6A),
    onTransit: Color(0xFFFFFFFF),
    transitContainer: Color(0xFFDDEBE8),
    onTransitContainer: Color(0xFF23403C),
    favorite: Color(0xFFC2506A),
    userLocation: Color(0xFF3B6FB6),
  );

  static const BrandColors dark = BrandColors(
    dealBg: Color(0xFF33291C),
    dealFg: Color(0xFFD9C08F),
    studentBg: Color(0xFF232C38),
    studentFg: Color(0xFFAFC3DE),
    openBg: Color(0xFF26302A),
    openFg: Color(0xFFB7CDB0),
    closedBg: Color(0xFF2B2623),
    closedFg: Color(0xFFA9A098),
    transit: Color(0xFF9CC5BE),
    onTransit: Color(0xFF13201E),
    transitContainer: Color(0xFF22302E),
    onTransitContainer: Color(0xFFCFE3DF),
    favorite: Color(0xFFE3909E),
    userLocation: Color(0xFF8FB3E0),
  );

  @override
  BrandColors copyWith({
    Color? dealBg,
    Color? dealFg,
    Color? studentBg,
    Color? studentFg,
    Color? openBg,
    Color? openFg,
    Color? closedBg,
    Color? closedFg,
    Color? transit,
    Color? onTransit,
    Color? transitContainer,
    Color? onTransitContainer,
    Color? favorite,
    Color? userLocation,
  }) {
    return BrandColors(
      dealBg: dealBg ?? this.dealBg,
      dealFg: dealFg ?? this.dealFg,
      studentBg: studentBg ?? this.studentBg,
      studentFg: studentFg ?? this.studentFg,
      openBg: openBg ?? this.openBg,
      openFg: openFg ?? this.openFg,
      closedBg: closedBg ?? this.closedBg,
      closedFg: closedFg ?? this.closedFg,
      transit: transit ?? this.transit,
      onTransit: onTransit ?? this.onTransit,
      transitContainer: transitContainer ?? this.transitContainer,
      onTransitContainer: onTransitContainer ?? this.onTransitContainer,
      favorite: favorite ?? this.favorite,
      userLocation: userLocation ?? this.userLocation,
    );
  }

  @override
  BrandColors lerp(ThemeExtension<BrandColors>? other, double t) {
    if (other is! BrandColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return BrandColors(
      dealBg: mix(dealBg, other.dealBg),
      dealFg: mix(dealFg, other.dealFg),
      studentBg: mix(studentBg, other.studentBg),
      studentFg: mix(studentFg, other.studentFg),
      openBg: mix(openBg, other.openBg),
      openFg: mix(openFg, other.openFg),
      closedBg: mix(closedBg, other.closedBg),
      closedFg: mix(closedFg, other.closedFg),
      transit: mix(transit, other.transit),
      onTransit: mix(onTransit, other.onTransit),
      transitContainer: mix(transitContainer, other.transitContainer),
      onTransitContainer: mix(onTransitContainer, other.onTransitContainer),
      favorite: mix(favorite, other.favorite),
      userLocation: mix(userLocation, other.userLocation),
    );
  }
}

extension BrandColorsContext on BuildContext {
  /// 当前主题下的业务语义色。
  BrandColors get brand => Theme.of(this).extension<BrandColors>()!;
}
