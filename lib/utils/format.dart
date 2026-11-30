/// 简短价格，用在地图标记和列表：$12、$12.5。
String formatPriceShort(double value) {
  if (value == value.roundToDouble()) return '\$${value.toStringAsFixed(0)}';
  final oneDecimal = (value * 10).roundToDouble() / 10;
  if (oneDecimal == value) return '\$${value.toStringAsFixed(1)}';
  return '\$${value.toStringAsFixed(2)}';
}

/// 完整价格，用在详情页：$12.50。
String formatPriceFull(double value) => '\$${value.toStringAsFixed(2)}';

/// 距离：1 公里以内精确到 10 米，以上保留 1 位小数。
String formatDistance(double meters) {
  if (meters < 1000) return '${((meters / 10).round() * 10)} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

/// 日期：2026-11-30。
String formatDate(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}
