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

  static const BrandColors light = BrandColors(
    dealBg: Color(0xFFFEF3C7),
    dealFg: Color(0xFF92400E),
    studentBg: Color(0xFFDBEAFE),
    studentFg: Color(0xFF1E40AF),
    openBg: Color(0xFFDCFCE7),
    openFg: Color(0xFF15803D),
    closedBg: Color(0xFFF5F5F4),
    closedFg: Color(0xFF57534E),
    transit: Color(0xFF0F766E),
    onTransit: Color(0xFFFFFFFF),
    transitContainer: Color(0xFFCCFBF1),
    onTransitContainer: Color(0xFF134E4A),
    favorite: Color(0xFFE11D48),
    userLocation: Color(0xFF2563EB),
  );

  static const BrandColors dark = BrandColors(
    dealBg: Color(0xFF3A2A0A),
    dealFg: Color(0xFFFCD34D),
    studentBg: Color(0xFF172554),
    studentFg: Color(0xFF93C5FD),
    openBg: Color(0xFF14361F),
    openFg: Color(0xFF86EFAC),
    closedBg: Color(0xFF292524),
    closedFg: Color(0xFFA8A29E),
    transit: Color(0xFF2DD4BF),
    onTransit: Color(0xFF042F2E),
    transitContainer: Color(0xFF134E4A),
    onTransitContainer: Color(0xFFCCFBF1),
    favorite: Color(0xFFFB7185),
    userLocation: Color(0xFF60A5FA),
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
