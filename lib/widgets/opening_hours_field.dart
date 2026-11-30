import 'package:material_ui/material_ui.dart';

import '../models/opening_hours.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'filter_bar.dart';
import 'form_kit.dart';
import '../l10n/lang.dart';

/// 表单里选出来的营业时间：哪几天 + 一段或两段时间（中间休息时用两段）。
@immutable
class HoursValue {
  const HoursValue({
    this.days = const {1, 2, 3, 4, 5, 6, 7},
    this.open = '11:00',
    this.close = '21:00',
    this.split = false,
    this.open2 = '17:00',
    this.close2 = '21:00',
  });

  /// [DateTime.monday] (1) 到 [DateTime.sunday] (7)。
  final Set<int> days;
  final String open;
  final String close;

  /// true 表示中午休息，分两段营业。
  final bool split;
  final String open2;
  final String close2;

  /// 存进数据库的营业时间描述统一用中文（[toText]），界面上按当前语言显示。
  static const List<String> dayLabels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  static const List<String> dayLabelsEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  HoursValue copyWith({
    Set<int>? days,
    String? open,
    String? close,
    bool? split,
    String? open2,
    String? close2,
  }) {
    return HoursValue(
      days: days ?? this.days,
      open: open ?? this.open,
      close: close ?? this.close,
      split: split ?? this.split,
      open2: open2 ?? this.open2,
      close2: close2 ?? this.close2,
    );
  }

  /// 校验：返回给用户看的错误，没问题返回 null。
  String? validate() {
    if (days.isEmpty) return tr('选一下哪几天营业', 'Choose the days it opens');
    final o1 = parseClock(open)!;
    final c1 = parseClock(close)!;
    if (o1 == c1) return tr('开门和打烊时间不能一样', 'Opening and closing times cannot be the same');
    if (split) {
      if (c1 <= o1) return tr('第一段的打烊时间要晚于开门时间', 'The first closing time must be after the opening time');
      if (parseClock(open2)! <= c1) return tr('第二段要在第一段结束之后开始', 'The second session must start after the first ends');
      if (parseClock(open2) == parseClock(close2)) return tr('第二段的开门和打烊时间不能一样', 'The second session cannot open and close at the same time');
    }
    return null;
  }

  /// 转成数据库 `opening_hours` 的结构；不营业的日子写空数组。
  Map<String, List<List<String>>> toJson() {
    final ranges = [
      [open, close],
      if (split) [open2, close2],
    ];
    return {
      for (var day = 1; day <= 7; day++)
        OpeningHours.dayKeys[day - 1]: days.contains(day) ? ranges : [],
    };
  }

  /// 给人看的描述，比如"周一至周五 11:00–14:30、17:00–21:00，其余休息"。
  String toText() {
    final sorted = days.toList()..sort();
    final String dayText;
    if (sorted.length == 7) {
      dayText = '每天';
    } else if (_same(sorted, [1, 2, 3, 4, 5])) {
      dayText = '周一至周五';
    } else if (_same(sorted, [1, 2, 3, 4, 5, 6])) {
      dayText = '周一至周六';
    } else if (_same(sorted, [6, 7])) {
      dayText = '周末';
    } else {
      dayText = sorted.map((d) => dayLabels[d - 1]).join('、');
    }
    final times = [
      '$open–${closeLabel(close)}',
      if (split) '$open2–${closeLabel(close2)}',
    ].join('、');
    final rest = sorted.length < 7 ? '，其余休息' : '';
    return '$dayText $times$rest';
  }

  static bool _same(List<int> a, List<int> b) =>
      a.length == b.length && a.every(b.contains);

  /// 凌晨 5 点前的打烊时间显示为"次日"。
  static String closeLabel(String clock) =>
      parseClock(clock)! < 5 * 60 ? '次日 $clock' : clock;

  /// 下拉框里显示的打烊时间，跟随界面语言。
  static String closeLabelUi(String clock) => parseClock(clock)! < 5 * 60
      ? tr('次日 $clock', '$clock (next day)')
      : clock;
}

/// 营业时间选择器：全部用点选和下拉，不需要手打，避免格式填错。
///
/// 默认收起（营业时间选填）；打开后通过 [onChanged] 回传，收起时回传 null。
class OpeningHoursField extends StatefulWidget {
  const OpeningHoursField({super.key, required this.onChanged});

  final ValueChanged<HoursValue?> onChanged;

  @override
  State<OpeningHoursField> createState() => _OpeningHoursFieldState();
}

class _OpeningHoursFieldState extends State<OpeningHoursField> {
  bool _enabled = false;

  /// 开门时间：05:00–23:30，每半小时一档。
  static final List<String> _openSlots = [
    for (var m = 5 * 60; m < 24 * 60; m += 30) formatClock(m),
  ];

  /// 打烊时间：06:00–次日 04:00，每半小时一档。
  static final List<String> _closeSlots = [
    for (var m = 6 * 60; m <= 28 * 60; m += 30) formatClock(m),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('营业时间', 'Opening hours'), style: theme.textTheme.labelLarge),
                  Text(tr('知道的话填一下，App 会显示"营业中"', 'If you know them, we can show when it is open'), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Switch(
              value: _enabled,
              onChanged: (value) {
                setState(() => _enabled = value);
                widget.onChanged(value ? const HoursValue() : null);
              },
            ),
          ],
        ),
        AnimatedSize(
          duration: Motion.normal,
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: _enabled ? _picker(context) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _picker(BuildContext context) {
    return FormField<HoursValue>(
      initialValue: const HoursValue(),
      validator: (value) => value?.validate(),
      builder: (field) {
        final value = field.value ?? const HoursValue();
        void update(HoursValue next) {
          field.didChange(next);
          widget.onChanged(next);
        }

        return Padding(
          padding: const EdgeInsets.only(top: Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 快捷选择
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                children: [
                  for (final (label, days) in [
                    (tr('每天', 'Every day'), {1, 2, 3, 4, 5, 6, 7}),
                    (tr('工作日', 'Weekdays'), {1, 2, 3, 4, 5}),
                    (tr('周末', 'Weekends'), {6, 7}),
                  ])
                    FilterPill(
                      label: label,
                      icon: Icons.bolt,
                      onTap: () => update(value.copyWith(days: days)),
                    ),
                ],
              ),
              const SizedBox(height: Space.sm),
              // 逐天选择
              Wrap(
                spacing: Space.xs + 2,
                runSpacing: Space.xs + 2,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterPill(
                      label: tr(HoursValue.dayLabels[day - 1], HoursValue.dayLabelsEn[day - 1]),
                      selected: value.days.contains(day),
                      onTap: () {
                        final days = {...value.days};
                        if (!days.remove(day)) days.add(day);
                        update(value.copyWith(days: days));
                      },
                    ),
                ],
              ),
              const SizedBox(height: Space.md),
              _timeRow(
                context,
                open: value.open,
                close: value.close,
                onOpen: (v) => update(value.copyWith(open: v)),
                onClose: (v) => update(value.copyWith(close: v)),
              ),
              Row(
                children: [
                  Checkbox(
                    value: value.split,
                    onChanged: (checked) =>
                        update(value.copyWith(split: checked ?? false)),
                  ),
                  Flexible(
                    child: Text(
                      tr('中午休息（分两段营业）', 'Closed for a break midday (two sessions)'),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              if (value.split)
                _timeRow(
                  context,
                  open: value.open2,
                  close: value.close2,
                  onOpen: (v) => update(value.copyWith(open2: v)),
                  onClose: (v) => update(value.copyWith(close2: v)),
                ),
              const SizedBox(height: Space.sm),
              Text(
                tr('将显示为：${value.toText()}', 'Will show as: ${value.toText()}'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              FieldError(field.errorText),
            ],
          ),
        );
      },
    );
  }

  Widget _timeRow(
    BuildContext context, {
    required String open,
    required String close,
    required ValueChanged<String> onOpen,
    required ValueChanged<String> onClose,
  }) {
    DropdownButtonFormField<String> dropdown({
      required String label,
      required String value,
      required List<String> slots,
      required ValueChanged<String> onChanged,
      required String Function(String) display,
    }) {
      return DropdownButtonFormField<String>(
        // value 变化时重建，保证显示同步
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        menuMaxHeight: 320,
        borderRadius: BorderRadius.circular(Radii.md),
        decoration: fieldDecoration(context, label: label, dense: true),
        items: [
          for (final slot in slots)
            DropdownMenuItem(value: slot, child: Text(display(slot))),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Row(
        children: [
          Expanded(
            child: dropdown(
              label: tr('开门', 'Opens'),
              value: open,
              slots: _openSlots,
              onChanged: onOpen,
              display: (s) => s,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Space.sm),
            child: Text('—'),
          ),
          Expanded(
            child: dropdown(
              label: tr('打烊', 'Closes'),
              value: close,
              slots: _closeSlots,
              onChanged: onClose,
              display: HoursValue.closeLabelUi,
            ),
          ),
        ],
      ),
    );
  }
}
