import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../models/submission.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'form_kit.dart';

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
    if (text.isEmpty) return '写点什么吧';
    if (text.length < 5) return '再多写几个字（至少 5 个字）';
    if (text.length > 1000) return '最多 1000 个字';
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
        const SnackBar(content: Text('收到了，谢谢你的反馈！')),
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
      title: '意见反馈',
      subtitle: '想要的功能、遇到的问题、哪里数据不准，都可以告诉我们。',
      submitLabel: '发送',
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        const FieldLabel('反馈类型', required: true),
        ChoicePillsField<FeedbackKind>(
          options: FeedbackKind.values,
          labelOf: (k) => k.label,
          iconOf: (k) => k.icon,
          value: _kind,
          requiredMessage: '选一个类型',
          onChanged: (value) => setState(() => _kind = value),
        ),
        const SizedBox(height: Space.lg),
        const FieldLabel('具体内容', required: true),
        TextFormField(
          controller: _message,
          minLines: 4,
          maxLines: 8,
          maxLength: 1000,
          validator: _validateMessage,
          decoration: fieldDecoration(
            context,
            hint: '比如：希望能按"有座位"筛选；手机上地图有时加载很慢……',
          ),
        ),
        const SizedBox(height: Space.sm),
        const FieldLabel('你的邮箱', hint: '选填，方便回复你'),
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
