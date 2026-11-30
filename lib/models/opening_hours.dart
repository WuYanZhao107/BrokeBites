import 'package:material_ui/material_ui.dart';
import '../l10n/lang.dart';

/// 营业状态。
enum OpenState { open, closingSoon, closed, unknown }

/// 某一时刻的营业状态，附带距离状态变化还有多久。
@immutable
class OpenStatus {
  const OpenStatus(this.state, {this.minutesLeft, this.opensAt});

  static const OpenStatus unknown = OpenStatus(OpenState.unknown);

  final OpenState state;

  /// 营业中：距离打烊还有多少分钟。
  final int? minutesLeft;

  /// 休息中：今天稍后几点开门（从 00:00 起算的分钟数）。
  final int? opensAt;

  bool get isOpen =>
      state == OpenState.open || state == OpenState.closingSoon;

  String get label => switch (state) {
        OpenState.open => tr('营业中', 'Open now'),
        OpenState.closingSoon => tr('${minutesLeft ?? 0} 分钟后打烊', 'Closes in ${minutesLeft ?? 0} min'),
        OpenState.closed =>
          opensAt == null ? tr('今日已打烊', 'Closed today') : tr('${formatClock(opensAt!)} 开门', 'Opens at ${formatClock(opensAt!)}'),
        OpenState.unknown => tr('时间待补充', 'Hours unknown'),
      };
}

/// 一段营业时间，单位为从 00:00 起算的分钟数。
/// [end] 可以大于 1440，表示营业到第二天凌晨。
@immutable
class TimeRange {
  const TimeRange(this.start, this.end);

  final int start;
  final int end;
}

/// 结构化营业时间，对应数据库里的 `opening_hours` jsonb 字段：
///
/// ```json
/// {"mon": [["11:00", "14:30"], ["17:00", "21:00"]], "sun": []}
/// ```
///
/// 某天的 key 缺失或为空数组，表示当天休息。
@immutable
class OpeningHours {
  const OpeningHours(this.days);

  /// key 为 [DateTime.monday] (1) 到 [DateTime.sunday] (7)。
  final Map<int, List<TimeRange>> days;

  static const List<String> dayKeys = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];

  /// 英文的营业时间描述，比如 "Mon–Fri 11:00–21:00 · Sat–Sun closed"。
  /// 数据库里的 `opening_hours_text` 是中文，英文界面用这个代替。
  String describeEn() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    String rangesOf(int day) {
      final ranges = days[day] ?? const <TimeRange>[];
      if (ranges.isEmpty) return 'closed';
      return ranges
          .map((r) => '${formatClock(r.start)}–${formatClock(r.end)}')
          .join(', ');
    }

    // 相邻且时间相同的日子合并成一组
    final groups = <(int, int, String)>[];
    for (var day = 1; day <= 7; day++) {
      final text = rangesOf(day);
      if (groups.isNotEmpty && groups.last.$3 == text) {
        groups.last = (groups.last.$1, day, text);
      } else {
        groups.add((day, day, text));
      }
    }
    if (groups.length == 1) return 'Daily ${groups.single.$3}';
    return groups.map((g) {
      final (from, to, text) = g;
      final label = from == to
          ? names[from - 1]
          : '${names[from - 1]}–${names[to - 1]}';
      return '$label $text';
    }).join(' · ');
  }

  /// 距打烊少于这个分钟数时显示"即将打烊"。
  static const int closingSoonThreshold = 45;

  factory OpeningHours.fromJson(Map<String, dynamic> json) {
    final days = <int, List<TimeRange>>{};
    for (var i = 0; i < dayKeys.length; i++) {
      final raw = json[dayKeys[i]];
      if (raw is! List) continue;
      final ranges = <TimeRange>[];
      for (final item in raw) {
        if (item is! List || item.length != 2) continue;
        final start = parseClock(item[0]);
        final end = parseClock(item[1]);
        if (start == null || end == null) continue;
        ranges.add(TimeRange(start, end <= start ? end + 1440 : end));
      }
      days[i + 1] = ranges;
    }
    return OpeningHours(days);
  }

  /// 计算 [now] 时刻的营业状态。
  ///
  /// 直接使用设备本地时间：用户在墨尔本时即为墨尔本时间。
  OpenStatus statusAt(DateTime now) {
    final minute = now.hour * 60 + now.minute;
    final today = days[now.weekday] ?? const <TimeRange>[];
    final yesterdayKey =
        now.weekday == DateTime.monday ? DateTime.sunday : now.weekday - 1;
    final yesterday = days[yesterdayKey] ?? const <TimeRange>[];

    int? minutesLeft;
    for (final range in today) {
      if (minute >= range.start && minute < range.end) {
        minutesLeft = range.end - minute;
      }
    }
    // 前一天营业到今天凌晨的时段
    for (final range in yesterday) {
      final overflow = range.end - 1440;
      if (overflow > 0 && minute < overflow) {
        minutesLeft = overflow - minute;
      }
    }

    if (minutesLeft != null) {
      return OpenStatus(
        minutesLeft <= closingSoonThreshold
            ? OpenState.closingSoon
            : OpenState.open,
        minutesLeft: minutesLeft,
      );
    }

    int? opensAt;
    for (final range in today) {
      if (range.start > minute && (opensAt == null || range.start < opensAt)) {
        opensAt = range.start;
      }
    }
    return OpenStatus(OpenState.closed, opensAt: opensAt);
  }
}

/// 把 "HH:mm" 解析为分钟数，格式不对返回 null。
int? parseClock(Object? value) {
  if (value is! String) return null;
  final parts = value.trim().split(':');
  if (parts.length != 2) return null;
  final hours = int.tryParse(parts[0]);
  final minutes = int.tryParse(parts[1]);
  if (hours == null || minutes == null) return null;
  if (hours < 0 || hours > 24 || minutes < 0 || minutes > 59) return null;
  return hours * 60 + minutes;
}

/// 把分钟数格式化为 "HH:mm"。
String formatClock(int minutes) {
  final normalized = minutes % 1440;
  final h = (normalized ~/ 60).toString().padLeft(2, '0');
  final m = (normalized % 60).toString().padLeft(2, '0');
  return '$h:$m';
}
