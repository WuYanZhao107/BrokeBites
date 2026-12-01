import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import '../l10n/lang.dart';

/// 搜索框：输入防抖 200ms，有内容时淡入清除按钮。
class SearchField extends StatefulWidget {
  const SearchField({super.key, this.dense = false, this.onGlass = false});

  final bool dense;

  /// 放在玻璃胶囊里时去掉自身底色和描边。
  final bool onGlass;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  bool _synced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 手机/桌面布局切换时会新建搜索框，只在第一次带上已有的搜索词。
    if (_synced) return;
    _synced = true;
    _controller.text = AppScope.read(context).query;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {}); // 刷新清除按钮的显示
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) AppScope.read(context).setQuery(value);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {});
    AppScope.read(context).setQuery('');
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.isNotEmpty;
    final decoration = fieldDecoration(
      context,
      hint: tr('搜店名、菜系、折扣…', 'Search places, cuisines, deals…'),
      dense: widget.dense,
      prefixIcon: const Icon(Icons.search),
      suffixIcon: AnimatedOpacity(
        opacity: hasText ? 1 : 0,
        duration: Motion.fast,
        child: IgnorePointer(
          ignoring: !hasText,
          child: IconButton(
            tooltip: tr('清除', 'Clear'),
            icon: const Icon(Icons.close, size: 20),
            onPressed: _clear,
          ),
        ),
      ),
    );
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      decoration: widget.onGlass
          ? decoration.copyWith(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: Space.md),
            )
          : decoration,
    );
  }
}
