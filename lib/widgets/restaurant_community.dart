import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../data/restaurant_repository.dart';
import '../models/restaurant.dart';
import '../models/review.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import 'adaptive_panel.dart';
import 'common.dart';
import 'photo_viewer.dart';
import 'review_forms.dart';
import 'star_rating.dart';
import '../l10n/lang.dart';

/// 详情页下半部分：菜单、网友实拍、点评列表。
///
/// 打开详情时才加载，避免首页一次性拉取所有店的点评。
class RestaurantCommunity extends StatefulWidget {
  const RestaurantCommunity({
    super.key,
    required this.restaurant,
    required this.repository,
  });

  final Restaurant restaurant;
  final RestaurantRepository repository;

  @override
  State<RestaurantCommunity> createState() => _RestaurantCommunityState();
}

class _RestaurantCommunityState extends State<RestaurantCommunity> {
  late Future<(List<Dish>, List<Review>)> _future = _load();

  Future<(List<Dish>, List<Review>)> _load() async {
    final id = widget.restaurant.id;
    final menu = widget.repository.fetchMenu(id);
    final reviews = widget.repository.fetchReviews(id);
    return (await menu, await reviews);
  }

  void _reload() => setState(() => _future = _load());

  @override
  void didUpdateWidget(RestaurantCommunity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant.id != widget.restaurant.id) _reload();
  }

  void _writeReview() => showAdaptivePanel<void>(
        context,
        builder: (_) => ReviewForm(
          restaurant: widget.restaurant,
          onSubmitted: _reload,
        ),
      );

  void _suggestDish() => showAdaptivePanel<void>(
        context,
        builder: (_) => DishForm(restaurant: widget.restaurant),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<Dish>, List<Review>)>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return _Section(
            title: tr('菜单与点评', 'Menu & reviews'),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    error is AppException ? error.message : tr('加载失败了', 'Failed to load'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(onPressed: _reload, child: Text(tr('重试', 'Retry'))),
              ],
            ),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.xxl),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        final (menu, reviews) = data;
        final photos = [for (final r in reviews) ...r.photoUrls];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MenuSection(menu: menu, onSuggest: _suggestDish),
            if (photos.isNotEmpty) _PhotoWall(urls: photos),
            _ReviewSection(reviews: reviews, onWrite: _writeReview),
          ],
        );
      },
    );
  }
}

/// 小节：标题 + 右侧操作 + 内容。
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          const SizedBox(height: Space.lg),
          Row(
            children: [
              Expanded(
                child: Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: Space.sm),
          child,
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.menu, required this.onSuggest});

  final List<Dish> menu;
  final VoidCallback onSuggest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;

    return _Section(
      title: tr('菜单', 'Menu'),
      action: TextButton.icon(
        onPressed: onSuggest,
        icon: const Icon(Icons.add, size: 18),
        label: Text(tr('补充菜品', 'Add a dish')),
      ),
      child: menu.isEmpty
          ? Text(tr('还没有录入菜单，吃过的话帮忙补充一道吧', 'No menu yet. Been here? Add a dish you tried'), style: theme.textTheme.bodySmall)
          : Column(
              children: [
                for (final dish in menu)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: Space.sm,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(dish.name, style: theme.textTheme.bodyLarge),
                                  if (dish.isSignature)
                                    Tag(
                                      label: tr('招牌', 'Signature'),
                                      icon: Icons.local_fire_department,
                                      background: brand.dealBg,
                                      foreground: brand.dealFg,
                                    ),
                                ],
                              ),
                              if (dish.note != null)
                                Text(dish.note!, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        if (dish.price != null)
                          Text(
                            formatPriceFull(dish.price!),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// 网友实拍：横向滑动的照片墙。
class _PhotoWall extends StatelessWidget {
  const _PhotoWall({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: tr('网友实拍 · ${urls.length}', 'Photos · ${urls.length}'),
      child: SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
          itemBuilder: (context, index) => PhotoThumb(
            url: urls[index],
            size: 104,
            onTap: () => showPhotoViewer(context, urls: urls, initialIndex: index),
          ),
        ),
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  const _ReviewSection({required this.reviews, required this.onWrite});

  final List<Review> reviews;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: reviews.isEmpty ? tr('点评', 'Reviews') : tr('点评 · ${reviews.length}', 'Reviews · ${reviews.length}'),
      action: FilledButton.tonalIcon(
        onPressed: onWrite,
        icon: const Icon(Icons.rate_review_outlined, size: 18),
        label: Text(tr('写点评', 'Write a review')),
      ),
      child: reviews.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.md),
              child: Text(
                tr('还没有人点评，来当第一个吧', 'No reviews yet. Be the first!'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : Column(
              children: [
                for (final review in reviews) _ReviewTile(review: review),
              ],
            ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final urls = review.photoUrls;
    final initial = review.nickname.characters.first;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            child: Text(initial, style: theme.textTheme.labelLarge),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        review.nickname,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(formatDate(review.createdAt), style: theme.textTheme.bodySmall),
                  ],
                ),
                const SizedBox(height: Space.xxs),
                StarRow(value: review.rating.toDouble(), size: 14),
                const SizedBox(height: Space.xs),
                Text(review.comment, style: theme.textTheme.bodyMedium),
                if (urls.isNotEmpty) ...[
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    children: [
                      for (var i = 0; i < urls.length; i++)
                        PhotoThumb(
                          url: urls[i],
                          size: 72,
                          onTap: () => showPhotoViewer(
                            context,
                            urls: urls,
                            initialIndex: i,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
