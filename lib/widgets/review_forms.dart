import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../models/restaurant.dart';
import '../models/review.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../utils/image_compress.dart';
import 'form_kit.dart';
import 'star_rating.dart';
import '../l10n/lang.dart';

const int _maxPhotos = 3;
const int _maxPhotoBytes = 5 * 1024 * 1024;
const Set<String> _allowedMimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

/// 写点评：打分（必填）+ 文字（必填）+ 昵称（选填）+ 最多 3 张照片（选填）。
class ReviewForm extends StatefulWidget {
  const ReviewForm({super.key, required this.restaurant, this.onSubmitted});

  final Restaurant restaurant;

  /// 发布成功后回调（用来刷新详情页的点评列表）。
  final VoidCallback? onSubmitted;

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  final _nickname = TextEditingController();
  final List<PickedPhoto> _photos = [];
  int? _rating;
  bool _submitting = false;
  bool _picking = false;
  int _uploaded = 0;
  String? _submitError;
  String? _photoError;

  @override
  void dispose() {
    _comment.dispose();
    _nickname.dispose();
    super.dispose();
  }

  String? _validateComment(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 5) return tr('至少写 5 个字，说说好不好吃、值不值', 'Write at least 5 characters: was it tasty and worth it?');
    if (text.length > 500) return tr('最多 500 个字', '500 characters max');
    return null;
  }

  String? _validateNickname(String? value) =>
      (value?.trim().length ?? 0) > 20 ? tr('昵称最多 20 个字', 'Nickname: 20 characters max') : null;

  Future<void> _pickPhotos() async {
    final remaining = _maxPhotos - _photos.length;
    if (remaining <= 0) return;
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      // 不让插件缩放（它会保留 PNG 格式，截图依然很大），统一由下面压缩成 JPEG
      final files = await ImagePicker().pickMultiImage(limit: remaining);
      final picked = <PickedPhoto>[];
      String? error;
      // 几张图同时压缩
      final results = await Future.wait(
        files.take(remaining).map((file) async {
          final bytes = await file.readAsBytes();
          return compressImage(bytes, file.mimeType ?? _guessMime(file.name));
        }),
      );
      for (final image in results) {
        if (!_allowedMimeTypes.contains(image.mimeType)) {
          error = tr('这张图片的格式不支持，换一张 JPG / PNG 试试', 'This image format is not supported. Try a JPG or PNG');
        } else if (image.bytes.length > _maxPhotoBytes) {
          error = tr('有图片压缩后仍超过 5MB，已跳过', 'A photo was still over 5MB after compression and was skipped');
        } else {
          picked.add(PickedPhoto(bytes: image.bytes, mimeType: image.mimeType));
        }
      }
      if (!mounted) return;
      setState(() {
        _photos.addAll(picked);
        _photoError = error;
      });
    } on PlatformException {
      if (mounted) setState(() => _photoError = tr('没能打开相册，再试一次', 'Could not open your photos. Please try again'));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  static String _guessMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nickname = trimOrNull(_nickname.text);

    setState(() {
      _submitting = true;
      _uploaded = 0;
    });
    try {
      await state.restaurantRepository.submitReview(
        ReviewDraft(
          restaurantId: widget.restaurant.id,
          rating: _rating!,
          comment: _comment.text.trim(),
          nickname: nickname,
          photos: List.unmodifiable(_photos),
        ),
        onProgress: (count) {
          if (mounted) setState(() => _uploaded = count);
        },
      );
      widget.onSubmitted?.call();
      await state.refreshRatings();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(tr('点评发布啦，谢谢分享！', 'Review posted. Thanks for sharing!'))));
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
    final submitLabel = _submitting && _photos.isNotEmpty
        ? tr('上传照片 $_uploaded/${_photos.length}', 'Uploading photos $_uploaded/${_photos.length}')
        : tr('发布点评', 'Post review');

    return FormPanel(
      formKey: _formKey,
      title: tr('点评 ${widget.restaurant.name}', 'Review ${widget.restaurant.name}'),
      subtitle: tr('真实的体验最有用：价格、分量、味道、排队情况都可以写。', 'Real experiences help most: price, portion size, taste, wait times.'),
      submitLabel: submitLabel,
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        FieldLabel(tr('打分', 'Rating'), required: true),
        StarRatingField(
          value: _rating,
          onChanged: (value) => setState(() => _rating = value),
        ),
        const SizedBox(height: Space.lg),
        FieldLabel(tr('点评', 'Reviews'), required: true),
        TextFormField(
          controller: _comment,
          minLines: 3,
          maxLines: 6,
          maxLength: 500,
          validator: _validateComment,
          decoration: fieldDecoration(
            context,
            hint: tr('比如：牛腩饭 \$9.99 分量很足，饭点要排 10 分钟', 'e.g. Beef brisket rice for \$9.99, generous portion, 10 min queue at lunch'),
          ),
        ),
        const SizedBox(height: Space.sm),
        FieldLabel(tr('照片', 'Photos'), hint: tr('选填，最多 3 张实拍图', 'Optional, up to 3 of your own photos')),
        _PhotoStrip(
          photos: _photos,
          picking: _picking,
          onAdd: _photos.length < _maxPhotos ? _pickPhotos : null,
          onRemove: (index) => setState(() => _photos.removeAt(index)),
        ),
        FieldError(_photoError),
        const SizedBox(height: Space.lg),
        FieldLabel(tr('昵称', 'Nickname'), hint: tr('选填，不填显示"匿名穷鬼"', 'Optional, shown as "Anonymous foodie" if left blank')),
        TextFormField(
          controller: _nickname,
          maxLength: 20,
          validator: _validateNickname,
          decoration: fieldDecoration(
            context,
            hint: tr('匿名穷鬼', 'Anonymous foodie'),
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        Text(
          tr('点评会公开显示，请不要写电话、邮箱等个人信息。', 'Reviews are public. Please do not include phone numbers, emails or other personal details.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// 已选照片缩略图 + 添加按钮。
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    required this.photos,
    required this.picking,
    required this.onAdd,
    required this.onRemove,
  });

  final List<PickedPhoto> photos;
  final bool picking;
  final VoidCallback? onAdd;
  final ValueChanged<int> onRemove;

  static const double _size = 88;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        for (var i = 0; i < photos.length; i++)
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.md),
                child: Image.memory(
                  photos[i].bytes,
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: -8,
                right: -8,
                child: IconButton.filled(
                  tooltip: tr('移除', 'Remove'),
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  style: IconButton.styleFrom(
                    backgroundColor: scheme.inverseSurface,
                    foregroundColor: scheme.onInverseSurface,
                    minimumSize: const Size(28, 28),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => onRemove(i),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        if (onAdd != null)
          SizedBox.square(
            dimension: _size,
            child: OutlinedButton(
              onPressed: picking ? null : onAdd,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
              ),
              child: picking
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_a_photo_outlined),
                        const SizedBox(height: Space.xs),
                        Text('${photos.length}/$_maxPhotos'),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

/// 补充一道菜：菜名、价格（只能输入数字）、备注，提交后待审核。
class DishForm extends StatefulWidget {
  const DishForm({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  State<DishForm> createState() => _DishFormState();
}

class _DishFormState extends State<DishForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _note = TextEditingController();
  final _contact = TextEditingController();
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    for (final c in [_name, _price, _note, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _submitting = true);
    try {
      await state.restaurantRepository.submitDish(
        DishDraft(
          restaurantId: widget.restaurant.id,
          name: _name.text.trim(),
          price: double.parse(_price.text.trim()),
          note: trimOrNull(_note.text),
          contact: trimOrNull(_contact.text),
        ),
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(tr('谢谢补充！审核后就会出现在菜单里', 'Thanks! It will appear on the menu after review'))),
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
      title: tr('补充一道菜', 'Add a dish'),
      subtitle: widget.restaurant.name,
      submitLabel: tr('提交', 'Submit'),
      submitting: _submitting,
      submitError: _submitError,
      onSubmit: _submit,
      children: [
        FieldLabel(tr('菜名', 'Dish name'), required: true),
        TextFormField(
          controller: _name,
          maxLength: 60,
          validator: (v) => (v?.trim().isEmpty ?? true) ? tr('菜名必填', 'Dish name is required') : null,
          decoration: fieldDecoration(context, hint: tr('比如：牛腩饭', 'e.g. Beef brisket rice')),
        ),
        FieldLabel(tr('价格（澳元）', 'Price (AUD)'), required: true),
        TextFormField(
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d{0,3}(\.\d{0,2})?')),
          ],
          validator: (v) {
            final price = double.tryParse(v?.trim() ?? '');
            if (price == null) return tr('填一个数字，比如 9.99', 'Enter a number, e.g. 9.99');
            if (price <= 0 || price >= 200) return tr('价格应在 \$0–\$199 之间', 'Price should be between \$0 and \$199');
            return null;
          },
          decoration: fieldDecoration(
            context,
            hint: '9.99',
            prefixIcon: const Icon(Icons.attach_money),
          ),
        ),
        const SizedBox(height: Space.lg),
        FieldLabel(tr('备注', 'Notes'), hint: tr('选填', 'Optional')),
        TextFormField(
          controller: _note,
          maxLength: 120,
          decoration: fieldDecoration(context, hint: tr('比如：分量大、周二半价', 'e.g. Big portions, half price on Tuesdays')),
        ),
        FieldLabel(tr('你的邮箱', 'Your email'), hint: tr('选填', 'Optional')),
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
