import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'filter_bar.dart';
import '../l10n/lang.dart';

/// 表单面板的统一外框：标题、说明、内容、底部按钮。
class FormPanel extends StatelessWidget {
  const FormPanel({
    super.key,
    required this.formKey,
    required this.title,
    required this.children,
    required this.submitLabel,
    required this.submitting,
    required this.onSubmit,
    this.subtitle,
    this.submitError,
  });

  final GlobalKey<FormState> formKey;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String submitLabel;
  final bool submitting;
  final VoidCallback onSubmit;
  final String? submitError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Space.xxl,
        Space.lg,
        Space.xxl,
        Space.xxl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            if (subtitle != null) ...[
              const SizedBox(height: Space.xs),
              Text(subtitle!, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: Space.xl),
            ...children,
            AnimatedSwitcher(
              duration: Motion.fast,
              child: submitError == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(submitError),
                      padding: const EdgeInsets.only(top: Space.md),
                      child: Text(
                        submitError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: Space.xxl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tr('取消', 'Cancel')),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: FilledButton(
                    onPressed: submitting ? null : onSubmit,
                    child: AnimatedSwitcher(
                      duration: Motion.fast,
                      child: submitting
                          ? Row(
                              key: const ValueKey('loading'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: Space.sm),
                                Flexible(
                                  child: Text(
                                    submitLabel,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            )
                          : Text(submitLabel, key: const ValueKey('label')),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 表单里的小节标题，[required] 时加红色星号。
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false, this.hint});

  final String text;
  final bool required;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text, style: theme.textTheme.labelLarge),
            if (required)
              TextSpan(
                text: ' *',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            if (hint != null)
              TextSpan(text: '  $hint', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// 单选胶囊组，作为表单字段参与校验。
class ChoicePillsField<T> extends StatelessWidget {
  const ChoicePillsField({
    super.key,
    required this.options,
    required this.labelOf,
    required this.value,
    required this.onChanged,
    this.iconOf,
    this.requiredMessage,
  });

  final List<T> options;
  final String Function(T option) labelOf;
  final IconData Function(T option)? iconOf;
  final T? value;
  final ValueChanged<T> onChanged;

  /// 不为 null 时表示必选，未选择时显示这条提示。
  final String? requiredMessage;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      initialValue: value,
      validator: (current) =>
          requiredMessage != null && current == null ? requiredMessage : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final option in options)
                FilterPill(
                  label: labelOf(option),
                  icon: iconOf?.call(option),
                  selected: field.value == option,
                  onTap: () {
                    field.didChange(option);
                    onChanged(option);
                  },
                ),
            ],
          ),
          FieldError(field.errorText),
        ],
      ),
    );
  }
}

/// 自定义字段下方的错误提示（淡入淡出）。
class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedSwitcher(
      duration: Motion.fast,
      child: message == null
          ? const SizedBox.shrink()
          : Padding(
              key: ValueKey(message),
              padding: const EdgeInsets.only(top: Space.sm, left: Space.xs),
              child: Text(
                message!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
    );
  }
}

/// 邮箱选填校验，几个表单共用。
String? validateOptionalEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return null;
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text);
  return ok ? null : tr('邮箱格式好像不对', 'That email does not look right');
}

/// 去掉首尾空格，空字符串返回 null。
String? trimOrNull(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}
