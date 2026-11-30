import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../models/submission.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'form_kit.dart';
import '../l10n/lang.dart';

/// 意见反馈：类型必选、内容 5–1000 字、邮箱选填。
/// 会附带屏幕宽度和主题，方便排查界面问题（不含任何个人信息）。
class FeedbackForm extends StatefulWidget {
  const FeedbackForm({super.key});

  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  final _formKey = GlobalKey<FormState>();
  final _message = TextEditingController();
  final _contact = TextEditingController();
  FeedbackKind? _kind;
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  String? _validateMessage(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return tr('写点什么吧', 'Please write something');
    if (text.length < 5) return tr('再多写几个字（至少 5 个字）', 'Please write a bit more (at least 5 characters)');
    if (text.length > 1000) return tr('最多 1000 个字', '1000 characters max');
    return null;
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final environment = <String, Object?>{
      'screenWidth': MediaQuery.sizeOf(context).width.round(),
      'brightness': Theme.of(context).brightness.name,
      'demoData': state.usesDemoData,
    };

    setState(() => _submitting = true);
    try {
      await state.restaurantRepository.submitFeedback(
        FeedbackDraft(
          kind: _kind!,
          message: _message.text.trim(),
          contact: trimOrNull(_contact.text),
          context: environment,
        ),
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(tr('收到了，谢谢你的反馈！', 'Got it, thanks for your feedback!'))),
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
    return FormPanel(
      formKey: _formKey,
      title: tr('意见反馈', 'Send feedback'),
      subtitle: tr('想要的功能、遇到的问题、哪里数据不准，都可以告诉我们。', 'Tell us about features you want, problems you hit, or data that looks wrong.'),
      submitLabel: tr('发送', 'Send'),
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        FieldLabel(tr('反馈类型', 'Type'), required: true),
        ChoicePillsField<FeedbackKind>(
          options: FeedbackKind.values,
          labelOf: (k) => k.label,
          iconOf: (k) => k.icon,
          value: _kind,
          requiredMessage: tr('选一个类型', 'Choose a type'),
          onChanged: (value) => setState(() => _kind = value),
        ),
        const SizedBox(height: Space.lg),
        FieldLabel(tr('具体内容', 'Details'), required: true),
        TextFormField(
          controller: _message,
          minLines: 4,
          maxLines: 8,
          maxLength: 1000,
          validator: _validateMessage,
          decoration: fieldDecoration(
            context,
            hint: tr('比如：希望能按"有座位"筛选；手机上地图有时加载很慢……', 'e.g. A filter for places with seating; the map loads slowly on my phone…'),
          ),
        ),
        const SizedBox(height: Space.sm),
        FieldLabel(tr('你的邮箱', 'Your email'), hint: tr('选填，方便回复你', 'Optional, so we can reply')),
        TextFormField(
          controller: _contact,
          keyboardType: TextInputType.emailAddress,
          validator: validateOptionalEmail,
          decoration: fieldDecoration(
            context,
            prefixIcon: const Icon(Icons.alternate_email),
          ),
        ),
      ],
    );
  }
}
