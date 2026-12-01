import 'package:material_ui/material_ui.dart';

import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import 'common.dart';
import 'glass.dart';
import 'pressable.dart';
import 'star_rating.dart';
import '../l10n/lang.dart';

/// 列表里的一家店：菜系图标 · 店名 · 标签 · 人均 · 收藏。
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final r = restaurant;
    final selected = state.selectedId == r.id;
    final status = r.statusAt(state.now);
    final rating = state.ratingOf(r.id);
    final meta = [
      r.cuisine.label,
      r.area,
      formatDistance(state.distanceTo(r)),
    ].join(' · ');

    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: tr('${r.name}，人均 ${formatPriceShort(r.pricePerPerson)}', '${r.name}, about ${formatPriceShort(r.pricePerPerson)} per person'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(SelectedStyle.of(context).background, scheme.surface)
              : scheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.md,
                Space.md,
                Space.sm,
                Space.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CuisineAvatar(cuisine: r.cuisine),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 第一行：店名 + 收藏
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.name,
                                style: textTheme.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            FavoriteButton(
                              isFavorite: state.isFavorite(r.id),
                              onPressed: () => state.toggleFavorite(r.id),
                              size: 20,
                              compact: true,
                            ),
                          ],
                        ),
                        // 第二行：菜系 · 区域 · 距离
                        Text.rich(
                          TextSpan(
                            children: [
                              if (rating != null) ...[
                                TextSpan(
                                  text: '★ ${rating.average.toStringAsFixed(1)}',
                                  style: TextStyle(
                                    color: starColor(context),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(text: ' (${rating.count}) · '),
                              ],
                              TextSpan(text: meta),
                            ],
                          ),
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Space.sm),
                        // 第三行：标签 + 人均（价格右对齐，和标签基线对齐）
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: Space.xs + 2,
                                runSpacing: Space.xs + 2,
                                children: [
                                  OpenStatusTag(status: status),
                                  if (r.hasDeal) const DealTag(),
                                  if (r.hasStudentDeal) const StudentTag(),
                                ],
                              ),
                            ),
                            const SizedBox(width: Space.sm),
                            Padding(
                              padding: const EdgeInsets.only(right: Space.xs),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: formatPriceShort(r.pricePerPerson),
                                      style: textTheme.titleMedium?.copyWith(
                                        color: scheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    TextSpan(
                                      text: tr(' /人', ' /person'),
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // 选中态描边：只动画透明度
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: Motion.normal,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Radii.lg),
                      border: Border.all(
                        color: SelectedStyle.of(context).border,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
