import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../models/restaurant.dart';
import '../models/submission.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import 'form_kit.dart';
import 'opening_hours_field.dart';

/// 推荐一家新店。
///
/// 能选的都用下拉 / 点选（菜系、区域、营业时间），人均只能输入数字，
/// 避免格式填错。提交后进入待审核，管理员确认后才会出现在地图上。
class SubmitRestaurantForm extends StatefulWidget {
  const SubmitRestaurantForm({super.key});

  @override
  State<SubmitRestaurantForm> createState() => _SubmitRestaurantFormState();
}

class _SubmitRestaurantFormState extends State<SubmitRestaurantForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _address = TextEditingController();
  final _deal = TextEditingController();
  final _student = TextEditingController();
  final _notes = TextEditingController();
  final _contact = TextEditingController();

  Cuisine? _cuisine;
  Area? _area;
  HoursValue? _hours;
  LatLng? _location;
  bool _locating = false;
  bool _submitting = false;
  String? _submitError;
  String? _locationMessage;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _price,
      _address,
      _deal,
      _student,
      _notes,
      _contact,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // ---- 校验 ----

  String? _validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '店名必填';
    if (text.length > 80) return '店名太长了';
    return null;
  }

  String? _validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null) return '填一个数字，比如 12.5';
    if (price < 1 || price > 199) return '人均应在 \$1–\$199 之间';
    return null;
  }

  String? _validateAddress(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 3) return '写一下街道地址，方便我们核实';
    return null;
  }

  // ---- 定位 ----

  Future<void> _useCurrentLocation() async {
    final state = AppScope.read(context);
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    final error = await state.locate();
    if (!mounted) return;
    final location = state.userLocation;
    final inMelbourne = location != null &&
        location.latitude > -38.2 &&
        location.latitude < -37.5 &&
        location.longitude > 144.5 &&
        location.longitude < 145.5;
    setState(() {
      _locating = false;
      if (error != null) {
        _locationMessage = error;
      } else if (!inMelbourne) {
        _locationMessage = '你现在好像不在墨尔本，位置先不带上';
      } else {
        _location = location;
      }
    });
  }

  // ---- 提交 ----

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final hours = _hours;

    setState(() => _submitting = true);
    try {
      await state.restaurantRepository.submitRestaurant(
        RestaurantSubmission(
          name: _name.text.trim(),
          pricePerPerson: double.parse(_price.text.trim()),
          cuisine: _cuisine!,
          area: _area!,
          address: _address.text.trim(),
          location: _location,
          deal: trimOrNull(_deal.text),
          studentDeal: trimOrNull(_student.text),
          openingHoursText: hours?.toText(),
          openingHoursJson: hours?.toJson(),
          notes: trimOrNull(_notes.text),
          contact: trimOrNull(_contact.text),
        ),
      );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('谢谢推荐！审核通过后就会出现在地图上')),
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
    final state = AppScope.of(context);
    final locating =
        _locating || state.locationStatus == LocationStatus.locating;
    const gap = SizedBox(height: Space.lg);

    return FormPanel(
      formKey: _formKey,
      title: '推荐一家便宜好吃的店',
      subtitle: '审核通过后会出现在地图上。带 * 的必填，其余知道就填。',
      submitLabel: '提交推荐',
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        const FieldLabel('店名', required: true),
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          validator: _validateName,
          decoration: fieldDecoration(context, hint: '和 Google Maps 上的名字一致'),
        ),
        gap,
        const FieldLabel('人均（澳元）', required: true, hint: '一个人吃饱大概多少钱'),
        TextFormField(
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          // 只允许输入数字和最多两位小数
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,2})?')),
          ],
          validator: _validatePrice,
          decoration: fieldDecoration(
            context,
            hint: '比如 12.5',
            prefixIcon: const Icon(Icons.attach_money),
          ),
        ),
        gap,
        const FieldLabel('菜系', required: true),
        DropdownButtonFormField<Cuisine>(
          initialValue: _cuisine,
          isExpanded: true,
          menuMaxHeight: 360,
          borderRadius: BorderRadius.circular(Radii.md),
          hint: const Text('选择菜系'),
          decoration: fieldDecoration(context),
          validator: (value) => value == null ? '选一下菜系' : null,
          items: [
            for (final cuisine in Cuisine.values)
              DropdownMenuItem(
                value: cuisine,
                child: Row(
                  children: [
                    Icon(cuisine.icon, size: 18),
                    const SizedBox(width: Space.sm),
                    Text(cuisine.label),
                  ],
                ),
              ),
          ],
          onChanged: (value) => setState(() => _cuisine = value),
        ),
        gap,
        const FieldLabel('区域', required: true),
        ChoicePillsField<Area>(
          options: Area.values,
          labelOf: (a) => a.label,
          iconOf: (_) => Icons.map_outlined,
          value: _area,
          requiredMessage: '选一下区域',
          onChanged: (value) => setState(() => _area = value),
        ),
        gap,
        const FieldLabel('地址', required: true),
        TextFormField(
          controller: _address,
          textInputAction: TextInputAction.next,
          validator: _validateAddress,
          decoration: fieldDecoration(
            context,
            hint: '比如 123 Swanston St',
            prefixIcon: const Icon(Icons.place_outlined),
          ),
        ),
        const SizedBox(height: Space.sm),
        _LocationButton(
          location: _location,
          locating: locating,
          message: _locationMessage,
          onPressed: _useCurrentLocation,
          onClear: () => setState(() => _location = null),
        ),
        gap,
        OpeningHoursField(onChanged: (value) => _hours = value),
        gap,
        const FieldLabel('折扣 / 特价', hint: '选填'),
        TextFormField(
          controller: _deal,
          maxLength: 200,
          decoration: fieldDecoration(context, hint: '比如：工作日午市套餐 \$12.9'),
        ),
        const FieldLabel('学生优惠', hint: '选填'),
        TextFormField(
          controller: _student,
          maxLength: 200,
          decoration: fieldDecoration(context, hint: '比如：出示学生卡 9 折'),
        ),
        const FieldLabel('备注', hint: '选填'),
        TextFormField(
          controller: _notes,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: fieldDecoration(context, hint: '招牌菜、排队情况、只收现金等'),
        ),
        const FieldLabel('你的邮箱', hint: '选填，方便我们联系你'),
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

/// "我就在店里，用当前位置"。
class _LocationButton extends StatelessWidget {
  const _LocationButton({
    required this.location,
    required this.locating,
    required this.message,
    required this.onPressed,
    required this.onClear,
  });

  final LatLng? location;
  final bool locating;
  final String? message;
  final VoidCallback onPressed;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;

    if (location != null) {
      return Row(
        children: [
          Icon(Icons.check_circle, size: 18, color: brand.openFg),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              '已带上你的当前位置',
              style: theme.textTheme.bodyMedium?.copyWith(color: brand.openFg),
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('去掉')),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: locating ? null : onPressed,
          icon: locating
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location, size: 18),
          label: const Text('我就在店里，带上当前位置（选填）'),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(left: Space.md),
            child: Text(message!, style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}
