import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import '../utils/geo.dart';
import 'adaptive_panel.dart';
import 'common.dart';
import 'glass.dart';
import 'report_form.dart';
import 'restaurant_community.dart';
import 'star_rating.dart';
import 'transit_panel.dart';
import '../l10n/lang.dart';

/// 店铺详情。手机上放在底部面板里，平板/桌面上是地图左侧的浮动卡片。
class RestaurantDetail extends StatelessWidget {
  const RestaurantDetail({
    super.key,
    required this.restaurantId,
    this.scrollController,
    this.onClose,
  });

  final String restaurantId;
  final ScrollController? scrollController;

  /// 传入时在右上角显示关闭按钮（桌面浮动卡片用）。
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = state.byId(restaurantId);
    if (r == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final brand = context.brand;
    final distance = state.distanceTo(r);
    final status = r.statusAt(state.now);
    final rating = state.ratingOf(r.id);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        Space.xxl,
        onClose == null ? 0 : Space.xl,
        Space.xxl,
        Space.xxl,
      ),
      children: [
        // ---- 标题 ----
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CuisineAvatar(cuisine: r.cuisine, size: 56),
            const SizedBox(width: Space.md + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name, style: textTheme.titleLarge),
                  const SizedBox(height: Space.xxs),
                  Text(
                    '${r.cuisine.label} · ${r.area} · ${tr(
                      '${formatDistance(distance)} · 步行 ${walkingMinutes(distance)} 分钟',
                      '${formatDistance(distance)} · ${walkingMinutes(distance)} min walk',
                    )}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            FavoriteButton(
              isFavorite: state.isFavorite(r.id),
              onPressed: () => state.toggleFavorite(r.id),
            ),
            if (onClose != null)
              IconButton(
                tooltip: tr('关闭', 'Close'),
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),

        // ---- 价格与营业状态 ----
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatPriceFull(r.pricePerPerson),
              style: textTheme.headlineMedium?.copyWith(color: scheme.primary),
            ),
            Padding(
              padding: const EdgeInsets.only(left: Space.xs, bottom: Space.xs),
              child: Text(tr('/ 人', '/ person'), style: textTheme.bodyMedium),
            ),
            const Spacer(),
            OpenStatusTag(status: status),
          ],
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            StarRow(value: rating?.average ?? 0, size: 18),
            const SizedBox(width: Space.sm),
            Text(
              rating == null
                  ? tr('还没有点评', 'No reviews yet')
                  : tr('${rating.average.toStringAsFixed(1)} · ${rating.count} 条点评', '${rating.average.toStringAsFixed(1)} · ${rating.count} reviews'),
              style: textTheme.bodyMedium,
            ),
          ],
        ),
        if (r.openingHoursText != null || r.openingHours != null) ...[
          const SizedBox(height: Space.sm),
          _InfoRow(
            icon: Icons.schedule,
            // 数据库里的描述是中文；英文界面根据结构化营业时间生成
            text: L10n.isEn && r.openingHours != null
                ? r.openingHours!.describeEn()
                : r.openingHoursText ?? r.openingHours!.describeEn(),
          ),
        ],
        const SizedBox(height: Space.lg),

        // ---- 折扣 / 学生价 ----
        if (r.hasDeal) ...[
          _HighlightCard(
            icon: Icons.local_offer,
            title: r.deal!,
            subtitle: r.dealHours,
            background: brand.dealBg,
            foreground: brand.dealFg,
          ),
          const SizedBox(height: Space.sm),
        ],
        if (r.hasStudentDeal) ...[
          _HighlightCard(
            icon: Icons.school,
            title: r.studentDeal!,
            subtitle: tr('记得带学生卡', 'Bring your student card'),
            background: brand.studentBg,
            foreground: brand.studentFg,
          ),
          const SizedBox(height: Space.sm),
        ],

        // ---- 其他信息 ----
        const SizedBox(height: Space.sm),
        if (r.address != null)
          _InfoRow(icon: Icons.place_outlined, text: r.address!),
        if (r.freeTramZone)
          _InfoRow(
            icon: Icons.tram,
            text: tr('在免费电车区内，坐电车过来不花钱', 'Inside the Free Tram Zone, so the tram here is free'),
            color: brand.transit,
          ),
        if (r.notes != null)
          _InfoRow(icon: Icons.sticky_note_2_outlined, text: r.notes!),
        if (r.verifiedAt != null)
          _InfoRow(
            icon: Icons.verified_outlined,
            text: tr('信息核实于 ${formatDate(r.verifiedAt!)}', 'Verified on ${formatDate(r.verifiedAt!)}'),
          ),
        if (r.isDemo)
          _InfoRow(
            icon: Icons.info_outline,
            text: tr('这是示例店铺，只用来演示界面', 'This is a sample place for demo purposes only'),
          ),
        const SizedBox(height: Space.xl),

        // ---- 操作 ----
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: SelectedStyle.of(context).background,
                foregroundColor: SelectedStyle.of(context).foreground,
                side: BorderSide(color: SelectedStyle.of(context).border, width: 1.5),
              ),
              onPressed: () => _open(context, _directionsUri(r)),
              icon: const Icon(Icons.directions_walk, size: 18),
              label: Text(tr('导航过去', 'Directions')),
            ),
            OutlinedButton.icon(
              onPressed: () => _open(context, _reviewsUri(r)),
              icon: const Icon(Icons.star_outline, size: 18),
              label: Text(tr('看评价', 'Google reviews')),
            ),
            OutlinedButton.icon(
              onPressed: () => showAdaptivePanel<void>(
                context,
                builder: (_) => TransitPanel(
                  repository: state.transitRepository,
                  at: r.location,
                  subtitle: tr('${r.name} 附近', 'Near ${r.name}'),
                ),
              ),
              icon: const Icon(Icons.directions_transit, size: 18),
              label: Text(tr('附近公交', 'Nearby transit')),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => showAdaptivePanel<void>(
              context,
              builder: (_) => ReportForm(restaurant: r),
            ),
            icon: const Icon(Icons.flag_outlined, size: 18),
            label: Text(tr('信息有误？告诉我们', 'Something wrong? Let us know')),
          ),
        ),
        RestaurantCommunity(
          key: ValueKey('community-${r.id}'),
          restaurant: r,
          repository: state.restaurantRepository,
        ),
      ],
    );
  }

  static Uri _directionsUri(Restaurant r) => Uri.https(
        'www.google.com',
        '/maps/dir/',
        {
          'api': '1',
          'destination': '${r.location.latitude},${r.location.longitude}',
          'travelmode': 'walking',
        },
      );

  static Uri _reviewsUri(Restaurant r) => Uri.https(
        'www.google.com',
        '/maps/search/',
        {
          'api': '1',
          'query': [r.name, r.address].whereType<String>().join(' '),
          if (r.googlePlaceId != null) 'query_place_id': r.googlePlaceId!,
        },
      );

  static Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(tr('打不开这个链接', 'Could not open this link'))));
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = color ?? theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.icon,
    required this.title,
    required this.background,
    required this.foreground,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(color: foreground),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: textTheme.bodySmall?.copyWith(color: foreground),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
