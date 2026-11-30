import 'dart:async';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../data/place_search.dart';
import '../models/place.dart';
import '../models/restaurant.dart';
import '../models/submission.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import 'form_kit.dart';
import 'opening_hours_field.dart';
import '../l10n/lang.dart';

/// 推荐一家新店。
///
/// 店名输入后自动搜索，选中结果就带上地址、坐标和区域；搜不到可以手动填。
/// 其余能选的都用下拉 / 点选（菜系、营业时间），人均只能输入数字，避免格式填错。
/// 提交后进入待审核，管理员确认后才会出现在地图上。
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
  final _areaText = TextEditingController();
  final _placeSearch = PlaceSearch();

  Cuisine? _cuisine;

  /// 从搜索结果里选中的地点；选中后地址、坐标、区域都用它的。
  PlaceResult? _place;

  /// 搜不到时切换成手动填写地址和区域。
  bool _manual = false;
  List<PlaceResult> _results = const [];
  bool _searching = false;
  bool _searched = false;
  String? _searchError;
  String? _placeError;
  Timer? _debounce;
  int _searchSeq = 0;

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
      _areaText,
    ]) {
      controller.dispose();
    }
    _debounce?.cancel();
    super.dispose();
  }

  // ---- 校验 ----

  String? _validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return tr('店名必填', 'Name is required');
    if (text.length > 80) return tr('店名太长了', 'Name is too long');
    return null;
  }

  String? _validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null) return tr('填一个数字，比如 12.5', 'Enter a number, e.g. 12.5');
    if (price < 1 || price > 199) return tr('人均应在 \$1–\$199 之间', 'Price per person should be between \$1 and \$199');
    return null;
  }

  String? _validateAddress(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 3) return tr('写一下街道地址，方便我们核实', 'Please enter a street address so we can check it');
    return null;
  }

  String? _validateArea(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return tr('写一下在哪个区，比如 Carlton', 'Enter the suburb, e.g. Carlton');
    if (text.length > 40) return tr('区域名太长了', 'Suburb name is too long');
    return null;
  }

  // ---- 搜索店名 ----

  void _onNameChanged(String value) {
    _debounce?.cancel();
    if (_manual || _place != null) return;
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => unawaited(_runSearch(value)),
    );
  }

  Future<void> _runSearch(String query) async {
    final seq = ++_searchSeq;
    if (query.trim().length < 2) {
      setState(() {
        _results = const [];
        _searched = false;
        _searchError = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchError = null;
    });
    final near = AppScope.read(context).userLocation;
    List<PlaceResult> results = const [];
    String? error;
    try {
      results = await _placeSearch.search(query, near: near);
    } on AppException catch (e) {
      error = e.message;
    } catch (_) {
      error = tr('搜索出了点问题，可以手动填写地址', 'Search ran into a problem. You can enter the address manually');
    }
    // 只采用最后一次搜索的结果
    if (!mounted || seq != _searchSeq) return;
    setState(() {
      _searching = false;
      _searched = true;
      _results = results;
      _searchError = error;
    });
  }

  void _pickPlace(PlaceResult place) {
    _debounce?.cancel();
    _searchSeq++;
    setState(() {
      _place = place;
      _results = const [];
      _searching = false;
      _placeError = null;
      _name.text = place.name;
    });
  }

  void _clearPlace() {
    setState(() {
      _place = null;
      _searched = false;
    });
    unawaited(_runSearch(_name.text));
  }

  void _setManual(bool manual) {
    _debounce?.cancel();
    _searchSeq++;
    setState(() {
      _manual = manual;
      _place = null;
      _results = const [];
      _searching = false;
      _searched = false;
      _placeError = null;
    });
    if (!manual) unawaited(_runSearch(_name.text));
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
        _locationMessage = tr('你现在好像不在墨尔本，位置先不带上', 'You do not seem to be in Melbourne, so your location was not added');
      } else {
        _location = location;
      }
    });
  }

  // ---- 提交 ----

  Future<void> _submit() async {
    setState(() {
      _submitError = null;
      _placeError = !_manual && _place == null
          ? tr('从搜索结果里选一家；搜不到的话点"手动填写地址"', 'Pick a result from the search, or tap "Enter address manually"')
          : null;
    });
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _placeError != null) return;
    final place = _place;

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
          area: place?.area ?? _areaText.text.trim(),
          address: place?.address ?? _address.text.trim(),
          location: place?.location ?? _location,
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
        SnackBar(content: Text(tr('谢谢推荐！审核通过后就会出现在地图上', 'Thanks! It will appear on the map once approved'))),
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

  /// 手动填写：区域、地址、可选的当前位置。
  List<Widget> _manualFields(BuildContext context, bool locating) => [
        const SizedBox(height: Space.sm),
        FieldLabel(tr('区域', 'Area'), required: true, hint: tr('店所在的 suburb', 'The suburb it is in')),
        TextFormField(
          controller: _areaText,
          textInputAction: TextInputAction.next,
          validator: _validateArea,
          decoration: fieldDecoration(
            context,
            hint: tr('比如 CBD、Carlton、Box Hill', 'e.g. CBD, Carlton, Box Hill'),
            prefixIcon: const Icon(Icons.map_outlined),
          ),
        ),
        const SizedBox(height: Space.lg),
        FieldLabel(tr('地址', 'Address'), required: true),
        TextFormField(
          controller: _address,
          textInputAction: TextInputAction.next,
          validator: _validateAddress,
          decoration: fieldDecoration(
            context,
            hint: tr('比如 123 Swanston St', 'e.g. 123 Swanston St'),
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
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _setManual(false),
            icon: const Icon(Icons.search, size: 18),
            label: Text(tr('改用搜索', 'Search instead')),
          ),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final locating =
        _locating || state.locationStatus == LocationStatus.locating;
    const gap = SizedBox(height: Space.lg);

    return FormPanel(
      formKey: _formKey,
      title: tr('推荐一家便宜好吃的店', 'Suggest a cheap, tasty place'),
      subtitle: tr('审核通过后会出现在地图上。带 * 的必填，其余知道就填。', 'It will appear on the map once approved. Fields marked * are required; fill in the rest if you know.'),
      submitLabel: tr('提交推荐', 'Submit'),
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        FieldLabel(
          tr('店名', 'Name'),
          required: true,
          hint: _manual ? null : tr('输入店名搜索，选中后自动填地址', 'Type to search, then pick a result to fill in the address'),
        ),
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          validator: _validateName,
          onChanged: _onNameChanged,
          decoration: fieldDecoration(
            context,
            hint: _manual ? tr('店名', 'Name') : tr('比如 Saizeriya', 'e.g. Saizeriya'),
            prefixIcon: Icon(_manual ? Icons.storefront_outlined : Icons.search),
          ),
        ),
        const SizedBox(height: Space.sm),
        if (_manual)
          ..._manualFields(context, locating)
        else if (_place case final place?)
          _PickedPlace(place: place, onClear: _clearPlace)
        else
          _SearchResults(
            results: _results,
            searching: _searching,
            searched: _searched,
            error: _searchError ?? _placeError,
            onPick: _pickPlace,
            onManual: () => _setManual(true),
          ),
        gap,
        FieldLabel(tr('人均（澳元）', 'Price per person (AUD)'), required: true, hint: tr('一个人吃饱大概多少钱', 'Roughly what one person spends for a full meal')),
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
            hint: tr('比如 12.5', 'e.g. 12.5'),
            prefixIcon: const Icon(Icons.attach_money),
          ),
        ),
        gap,
        FieldLabel(tr('菜系', 'Cuisine'), required: true),
        DropdownButtonFormField<Cuisine>(
          initialValue: _cuisine,
          isExpanded: true,
          menuMaxHeight: 360,
          borderRadius: BorderRadius.circular(Radii.md),
          hint: Text(tr('选择菜系', 'Choose a cuisine')),
          decoration: fieldDecoration(context),
          validator: (value) => value == null ? tr('选一下菜系', 'Please choose a cuisine') : null,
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
        OpeningHoursField(onChanged: (value) => _hours = value),
        gap,
        FieldLabel(tr('折扣 / 特价', 'Deals / specials'), hint: tr('选填', 'Optional')),
        TextFormField(
          controller: _deal,
          maxLength: 200,
          decoration: fieldDecoration(context, hint: tr('比如：工作日午市套餐 \$12.9', 'e.g. Weekday lunch set \$12.90')),
        ),
        FieldLabel(tr('学生优惠', 'Student deal'), hint: tr('选填', 'Optional')),
        TextFormField(
          controller: _student,
          maxLength: 200,
          decoration: fieldDecoration(context, hint: tr('比如：出示学生卡 9 折', 'e.g. 10% off with a student card')),
        ),
        FieldLabel(tr('备注', 'Notes'), hint: tr('选填', 'Optional')),
        TextFormField(
          controller: _notes,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          decoration: fieldDecoration(context, hint: tr('招牌菜、排队情况、只收现金等', 'Signature dishes, queues, cash only, etc.')),
        ),
        FieldLabel(tr('你的邮箱', 'Your email'), hint: tr('选填，方便我们联系你', 'Optional, so we can contact you')),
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
              tr('已带上你的当前位置', 'Your current location is attached'),
              style: theme.textTheme.bodyMedium?.copyWith(color: brand.openFg),
            ),
          ),
          TextButton(onPressed: onClear, child: Text(tr('去掉', 'Remove'))),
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
          label: Text(tr('我就在店里，带上当前位置（选填）', 'I am at the place now, attach my location (optional)')),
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

/// 选中的地点：显示地址和区域，可以重新选。
class _PickedPlace extends StatelessWidget {
  const _PickedPlace({required this.place, required this.onClear});

  final PlaceResult place;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.xs, Space.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 20, color: brand.openFg),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(place.address, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text(
                  tr('区域：${place.area} · 已带上坐标', 'Area: ${place.area} · location attached'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onClear, child: Text(tr('重选', 'Change'))),
        ],
      ),
    );
  }
}

/// 店名搜索结果列表。
class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.results,
    required this.searching,
    required this.searched,
    required this.error,
    required this.onPick,
    required this.onManual,
  });

  final List<PlaceResult> results;
  final bool searching;
  final bool searched;
  final String? error;
  final ValueChanged<PlaceResult> onPick;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (searching)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.sm),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (results.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, place) in results.indexed) ...[
                  if (i > 0) Divider(height: 1, color: scheme.outlineVariant),
                  InkWell(
                    onTap: () => onPick(place),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.md,
                        vertical: Space.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.place_outlined, size: 20, color: scheme.primary),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  place.name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(place.address, style: muted),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else if (searched && !searching && error == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Text(tr('没搜到，换个写法试试，或者手动填写', 'No results. Try another spelling or enter it manually'), style: muted),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Text(
              error!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onManual,
            icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
            label: Text(tr('搜不到？手动填写地址', "Can't find it? Enter address manually")),
          ),
        ),
      ],
    );
  }
}
