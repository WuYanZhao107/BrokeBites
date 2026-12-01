import 'package:material_ui/material_ui.dart';

import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../theme/brand_colors.dart';
import 'adaptive_panel.dart';
import 'glass.dart';
import 'pressable.dart';
import '../l10n/lang.dart';

/// 胶囊形筛选按钮。浮在地图上时是玻璃质感；选中态为淡底 + 主色描边，
/// 不整块填充主色。hover / 按下有缩放反馈。
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
    this.trailingIcon,
    this.elevated = false,
    this.iconColor,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final IconData? icon;
  final IconData? trailingIcon;

  /// 浮在地图上时加阴影，和底图区分开。
  final bool elevated;

  /// 未选中时图标的点缀色（如折扣用金色、营业中用绿色）。
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sel = SelectedStyle.of(context);
    final foreground = selected ? sel.foreground : scheme.onSurface;
    final iconFg = selected ? sel.foreground : (iconColor ?? scheme.onSurfaceVariant);

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: iconFg),
          const SizedBox(width: Space.xs + 2),
        ],
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: theme.textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: Space.xxs),
          Icon(trailingIcon, size: 18, color: foreground),
        ],
      ],
    );
    final pad = EdgeInsets.only(
      left: icon == null ? Space.md + 2 : Space.md,
      right: trailingIcon == null ? Space.md + 2 : Space.sm,
    );

    // 地图上：玻璃底，选中时叠一层淡色 + 描边
    if (elevated) {
      return Pressable(
        onTap: onTap,
        borderRadius: Radii.pill,
        hoverScale: 1.03,
        pressScale: 0.95,
        selected: selected,
        semanticLabel: label,
        child: SizedBox(
          height: 36,
          child: Glass(
            borderRadius: BorderRadius.circular(Radii.pill),
            child: AnimatedContainer(
              duration: Motion.fast,
              curve: Motion.curve,
              padding: pad,
              decoration: BoxDecoration(
                color: selected ? sel.background : Colors.transparent,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(
                  color: selected ? sel.border : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: row,
            ),
          ),
        ),
      );
    }

    return Pressable(
      onTap: onTap,
      borderRadius: Radii.pill,
      hoverScale: 1.03,
      pressScale: 0.95,
      selected: selected,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.curve,
        height: 36,
        padding: pad,
        decoration: selected
            ? BoxDecoration(
                color: sel.background,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: sel.border, width: 1.5),
              )
            : GlassTile.decoration(context, radius: Radii.pill, shadow: false),
        child: row,
      ),
    );
  }
}

/// 筛选栏：人均、菜系、区域、折扣、学生价、营业中、收藏。
///
/// 手机上横向滑动；平板/桌面侧栏里用 [wrap] 自动换行，全部选项一眼可见，
/// 不需要用鼠标横向拖动。
class FilterBar extends StatelessWidget {
  const FilterBar({
    super.key,
    this.padding = EdgeInsets.zero,
    this.elevated = false,
    this.wrap = false,
  });

  final EdgeInsets padding;
  final bool elevated;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final brand = context.brand;

    final pills = <Widget>[
      _MenuPill<PriceFilter>(
        label: state.price == PriceFilter.any ? tr('人均', 'Price') : state.price.label,
        icon: Icons.paid,
        iconColor: const Color(0xFFE0A800),
        selected: state.price != PriceFilter.any,
        elevated: elevated,
        options: PriceFilter.values,
        optionLabel: (p) => p.label,
        current: state.price,
        onSelected: state.setPrice,
      ),
      _MenuPill<DistanceFilter>(
        label: state.distance == DistanceFilter.any
            ? tr('距离', 'Distance')
            : state.distance.label,
        icon: Icons.near_me,
        iconColor: const Color(0xFF3B82F6),
        selected: state.distance != DistanceFilter.any,
        elevated: elevated,
        options: DistanceFilter.values,
        optionLabel: (d) => d.label,
        current: state.distance,
        onSelected: state.setDistance,
      ),
      FilterPill(
        label: switch (state.cuisines.length) {
          0 => tr('菜系', 'Cuisine'),
          1 => state.cuisines.first.label,
          final n => tr('菜系 · $n', 'Cuisine · $n'),
        },
        icon: Icons.ramen_dining,
        iconColor: const Color(0xFF10B981),
        trailingIcon: Icons.arrow_drop_down,
        selected: state.cuisines.isNotEmpty,
        elevated: elevated,
        onTap: () => showAdaptivePanel<void>(
          context,
          builder: (_) => const CuisinePicker(),
        ),
      ),
      _MenuPill<String?>(
        label: state.area ?? tr('区域', 'Area'),
        icon: Icons.location_on,
        iconColor: const Color(0xFFEF6C57),
        selected: state.area != null,
        elevated: elevated,
        options: [null, ...state.areas],
        optionLabel: (a) => a ?? tr('全部区域', 'All areas'),
        current: state.area,
        onSelected: state.setArea,
      ),
      FilterPill(
        label: tr('有折扣', 'Deals'),
        icon: Icons.local_offer,
        iconColor: const Color(0xFFF59E0B),
        selected: state.dealsOnly,
        elevated: elevated,
        onTap: state.toggleDealsOnly,
      ),
      FilterPill(
        label: tr('学生价', 'Student deals'),
        icon: Icons.school,
        iconColor: const Color(0xFF8B5CF6),
        selected: state.studentOnly,
        elevated: elevated,
        onTap: state.toggleStudentOnly,
      ),
      FilterPill(
        label: tr('营业中', 'Open now'),
        icon: Icons.watch_later,
        iconColor: const Color(0xFF22A06B),
        selected: state.openNow,
        elevated: elevated,
        onTap: state.toggleOpenNow,
      ),
      FilterPill(
        label: tr('收藏', 'Saved'),
        icon: Icons.favorite,
        iconColor: brand.favorite,
        selected: state.favoritesOnly,
        elevated: elevated,
        onTap: state.toggleFavoritesOnly,
      ),
      if (state.activeFilterCount > 0)
        FilterPill(
          label: tr('清除 ${state.activeFilterCount}', 'Clear ${state.activeFilterCount}'),
          icon: Icons.filter_alt_off_outlined,
          elevated: elevated,
          onTap: state.clearFilters,
        ),
    ];

    if (wrap) {
      return Padding(
        padding: padding,
        child: Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: pills,
        ),
      );
    }

    return SizedBox(
      // 留出阴影和缩放动画的空间
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding.copyWith(top: 4, bottom: 4),
        clipBehavior: Clip.none,
        itemCount: pills.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
        itemBuilder: (_, index) => pills[index],
      ),
    );
  }
}

/// 点击弹出单选菜单的筛选按钮。
class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({
    required this.label,
    required this.icon,
    this.iconColor,
    required this.selected,
    required this.elevated,
    required this.options,
    required this.optionLabel,
    required this.current,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final Color? iconColor;
  final bool selected;
  final bool elevated;
  final List<T> options;
  final String Function(T option) optionLabel;
  final T current;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MenuAnchor(
      menuChildren: [
        for (final option in options)
          MenuItemButton(
            onPressed: () => onSelected(option),
            leadingIcon: SizedBox(
              width: 20,
              child: option == current
                  ? Icon(Icons.check, size: 18, color: scheme.primary)
                  : null,
            ),
            child: Text(optionLabel(option)),
          ),
      ],
      builder: (context, controller, _) => FilterPill(
        label: label,
        icon: icon,
        iconColor: iconColor,
        trailingIcon: Icons.arrow_drop_down,
        selected: selected,
        elevated: elevated,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// 菜系多选面板。
class CuisinePicker extends StatelessWidget {
  const CuisinePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Space.xxl,
        Space.sm,
        Space.xxl,
        Space.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('想吃什么', 'What are you craving?'), style: textTheme.titleLarge),
          const SizedBox(height: Space.xs),
          Text(tr('可以多选，不选就是全部', 'Pick any number, or none for all'), style: textTheme.bodySmall),
          const SizedBox(height: Space.lg),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final cuisine in Cuisine.values)
                FilterPill(
                  label: cuisine.label,
                  icon: cuisine.icon,
                  selected: state.cuisines.contains(cuisine),
                  onTap: () => state.toggleCuisine(cuisine),
                ),
            ],
          ),
          const SizedBox(height: Space.xxl),
          Row(
            children: [
              TextButton(
                onPressed: state.cuisines.isEmpty ? null : state.clearCuisines,
                child: Text(tr('全部清除', 'Clear all')),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  state.cuisines.isEmpty
                      ? tr('看全部', 'Show all')
                      : tr('看 ${state.filtered.length} 家店', 'Show ${state.filtered.length} places'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 排序切换：胶囊形双选项，选中项浮起（只动画颜色和阴影，文字永不换行）。
class SortToggle extends StatelessWidget {
  const SortToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return Semantics(
      label: tr('排序方式', 'Sort by'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GlassTile.track(context),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final mode in SortMode.values)
                _SortOption(
                  mode: mode,
                  selected: state.sort == mode,
                  onTap: () => state.setSort(mode),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final SortMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;

    return Pressable(
      onTap: onTap,
      borderRadius: Radii.pill,
      hoverScale: 1,
      pressScale: 0.96,
      selected: selected,
      semanticLabel: mode.label,
      showHoverOverlay: !selected,
      child: AnimatedContainer(
        duration: Motion.fast,
        curve: Motion.curve,
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
        decoration: BoxDecoration(
          color: selected ? GlassTile.thumb(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.pill),
          boxShadow: selected ? Shadows.subtle(theme.brightness) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(mode.icon, size: 15, color: color),
            const SizedBox(width: Space.xs),
            Text(
              mode.label,
              maxLines: 1,
              softWrap: false,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
