import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'form_kit.dart';
import '../l10n/lang.dart';

/// 星星的颜色：琥珀色，亮/暗模式下都清晰。
Color starColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);

/// 只读的星级（支持半星），比如 4.3 → ★★★★☆。
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, this.size = 16});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = starColor(context);
    return Semantics(
      label: tr('${value.toStringAsFixed(1)} 星', '${value.toStringAsFixed(1)} stars'),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                value >= i
                    ? Icons.star_rounded
                    : value >= i - 0.5
                        ? Icons.star_half_rounded
                        : Icons.star_outline_rounded,
                size: size,
                color: color,
              ),
          ],
        ),
      ),
    );
  }
}

/// 打分输入：点星星选 1–5 分，选中的星星有回弹动画，下方显示文字说明。
class StarRatingField extends StatelessWidget {
  const StarRatingField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final int? value;
  final ValueChanged<int> onChanged;

  static List<String> get labels => [tr('踩雷', 'Avoid'), tr('一般', 'Meh'), tr('还行', 'Okay'), tr('好吃', 'Tasty'), tr('必吃', 'Must try')];

  @override
  Widget build(BuildContext context) {
    final color = starColor(context);
    final theme = Theme.of(context);

    return FormField<int>(
      initialValue: value,
      validator: (current) => current == null ? tr('点星星打个分', 'Tap the stars to rate') : null,
      builder: (field) {
        final current = field.value ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: tr('$i 星 · ${labels[i - 1]}', '$i stars · ${labels[i - 1]}'),
                    onPressed: () {
                      field.didChange(i);
                      onChanged(i);
                    },
                    icon: AnimatedScale(
                      scale: current == i ? 1.25 : 1,
                      duration: Motion.normal,
                      curve: Motion.emphasized,
                      child: Icon(
                        current >= i
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 34,
                        color: color,
                      ),
                    ),
                  ),
                const SizedBox(width: Space.sm),
                AnimatedSwitcher(
                  duration: Motion.fast,
                  child: Text(
                    current == 0 ? '' : labels[current - 1],
                    key: ValueKey(current),
                    style: theme.textTheme.titleMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            FieldError(field.errorText),
          ],
        );
      },
    );
  }
}
