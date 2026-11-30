import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../models/report.dart';
import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'filter_bar.dart';
import '../l10n/lang.dart';

/// "信息有误"反馈表单，带完整校验：类型必选、描述 5–500 字、邮箱格式（选填）。
class ReportForm extends StatefulWidget {
  const ReportForm({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _contactController = TextEditingController();
  ReportKind? _kind;
  bool _submitting = false;
  String? _submitError;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _messageController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  String? _validateMessage(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return tr('写一下具体情况吧', 'Please describe what is wrong');
    if (text.length < 5) return tr('再多写几个字（至少 5 个字）', 'Please write a bit more (at least 5 characters)');
    if (text.length > 500) return tr('最多 500 个字', '500 characters max');
    return null;
  }

  String? _validateContact(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return _emailPattern.hasMatch(text) ? null : tr('邮箱格式好像不对', 'That email does not look right');
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repository = AppScope.read(context).restaurantRepository;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final contact = _contactController.text.trim();

    setState(() => _submitting = true);
    try {
      await repository.submitReport(
        ReportDraft(
          restaurantId: widget.restaurant.id,
          kind: _kind!,
          message: _messageController.text.trim(),
          contact: contact.isEmpty ? null : contact,
        ),
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(tr('收到了，谢谢！我们会尽快核实', 'Thanks! We will check it soon'))),
      );
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _submitError = e.message;
        });
      }
    }
  }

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
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('信息有误？', 'Something wrong?'), style: theme.textTheme.titleLarge),
            const SizedBox(height: Space.xs),
            Text(widget.restaurant.name, style: theme.textTheme.bodySmall),
            const SizedBox(height: Space.xl),
            Text(tr('哪里不对', 'What is wrong'), style: theme.textTheme.labelLarge),
            const SizedBox(height: Space.sm),
            FormField<ReportKind>(
              validator: (value) => value == null ? tr('先选一个类型', 'Choose a type first') : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      for (final kind in ReportKind.values)
                        FilterPill(
                          label: kind.label,
                          selected: _kind == kind,
                          onTap: () {
                            setState(() => _kind = kind);
                            field.didChange(kind);
                          },
                        ),
                    ],
                  ),
                  AnimatedSwitcher(
                    duration: Motion.fast,
                    child: field.hasError
                        ? Padding(
                            key: const ValueKey('error'),
                            padding: const EdgeInsets.only(
                              top: Space.sm,
                              left: Space.xs,
                            ),
                            child: Text(
                              field.errorText!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.error,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.xl),
            TextFormField(
              controller: _messageController,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              validator: _validateMessage,
              decoration: fieldDecoration(
                context,
                label: tr('具体情况', 'Details'),
                hint: tr('比如：拉面涨到 \$15 了；午市套餐 11 月起取消了', 'e.g. Ramen is now \$15; the lunch special ended in November'),
              ),
            ),
            const SizedBox(height: Space.md),
            TextFormField(
              controller: _contactController,
              keyboardType: TextInputType.emailAddress,
              validator: _validateContact,
              decoration: fieldDecoration(
                context,
                label: tr('邮箱（选填）', 'Email (optional)'),
                hint: tr('方便我们回复你', 'So we can get back to you'),
                prefixIcon: const Icon(Icons.alternate_email),
              ),
            ),
            AnimatedSwitcher(
              duration: Motion.fast,
              child: _submitError == null
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(_submitError),
                      padding: const EdgeInsets.only(top: Space.md),
                      child: Text(
                        _submitError!,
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
                    onPressed: _submitting ? null : _submit,
                    child: AnimatedSwitcher(
                      duration: Motion.fast,
                      child: _submitting
                          ? SizedBox.square(
                              key: const ValueKey('loading'),
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : Text(tr('提交', 'Submit'), key: ValueKey('label')),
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
