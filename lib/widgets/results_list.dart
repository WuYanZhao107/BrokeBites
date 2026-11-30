import 'package:material_ui/material_ui.dart';

import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'app_menu.dart';
import 'common.dart';
import 'filter_bar.dart';
import 'restaurant_card.dart';

/// 店铺列表：加载 / 出错 / 无结果 / 分页列表四种状态。
///
/// 滚动到距底部 400px 以内时自动加载下一页。
/// [leading] 是放在列表最上方的 sliver（比如手机端的拖动条和标题）。
class ResultsList extends StatelessWidget {
  const ResultsList({
    super.key,
    required this.onOpen,
    this.controller,
    this.leading = const [],
    this.horizontalPadding = Space.lg,
  });

  final ValueChanged<Restaurant> onOpen;
  final ScrollController? controller;
  final List<Widget> leading;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 400 && state.hasMore) {
          state.loadMore();
        }
        return false;
      },
      child: CustomScrollView(
        controller: controller,
        slivers: [
          ...leading,
          ..._body(context, state),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xxl)),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppState state) {
    final padding = EdgeInsets.symmetric(horizontal: horizontalPadding);

    switch (state.status) {
      case LoadStatus.loading:
        return [
          SliverPadding(
            padding: padding,
            sliver: SliverList.separated(
              itemCount: 5,
              itemBuilder: (_, _) => const SkeletonCard(),
              separatorBuilder: (_, _) => const SizedBox(height: Space.md),
            ),
          ),
        ];
      case LoadStatus.error:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.cloud_off_outlined,
              title: '加载失败',
              message: state.errorMessage,
              actionLabel: '重试',
              onAction: state.load,
            ),
          ),
        ];
      case LoadStatus.ready:
        break;
    }

    final items = state.visible;
    if (items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.search_off,
            title: '没有符合条件的店',
            message: state.activeFilterCount > 0
                ? '换个关键词，或者放宽筛选条件试试'
                : '知道一家便宜好吃的？推荐给大家',
            actionLabel: state.activeFilterCount > 0 ? '清除筛选' : '推荐一家店',
            onAction: state.activeFilterCount > 0
                ? state.clearFilters
                : () => openSubmitRestaurant(context),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: padding,
        sliver: SliverList.separated(
          itemCount: items.length,
          itemBuilder: (_, index) {
            final restaurant = items[index];
            return FadeSlideIn(
              key: ValueKey(restaurant.id),
              index: index,
              child: RestaurantCard(
                restaurant: restaurant,
                onTap: () => onOpen(restaurant),
              ),
            );
          },
          separatorBuilder: (_, _) => const SizedBox(height: Space.md),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: Space.lg),
          child: Center(
            child: state.hasMore
                ? TextButton.icon(
                    onPressed: state.loadMore,
                    icon: const Icon(Icons.expand_more),
                    label: const Text('加载更多'),
                  )
                : Column(
                    children: [
                      Text(
                        '到底啦 · 共 ${state.filtered.length} 家',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: Space.md),
                      OutlinedButton.icon(
                        onPressed: () => openSubmitRestaurant(context),
                        icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                        label: const Text('没找到想吃的？推荐一家店'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    ];
  }
}

/// 列表顶部：结果数量、距离参考说明、排序切换、示例数据提示。
class ResultsHeader extends StatelessWidget {
  const ResultsHeader({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.status == LoadStatus.ready
                          ? '${state.filtered.length} 家店'
                          : '附近的店',
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      state.userLocation == null ? '距离按市中心计算' : '距离按你的位置计算',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SortToggle(),
            ],
          ),
          if (state.usesDemoData) ...[
            const SizedBox(height: Space.md),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.sm,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: Text(
                        '现在显示的是示例数据，连接 Supabase 后换成真实店铺',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: Space.md),
        ],
      ),
    );
  }
}
