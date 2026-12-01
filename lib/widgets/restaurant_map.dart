import 'package:flutter_map/flutter_map.dart';
// latlong2 也有一个 Path 类，只导入 LatLng，避免和绘图用的 Path 冲突
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/restaurant.dart';
import '../state/app_scope.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import 'glass.dart';
import 'pressable.dart';
import '../l10n/lang.dart';

/// 地图：OpenStreetMap 底图（暗色模式下加滤镜调暗）+ 价格标记 + 我的位置。
class RestaurantMap extends StatelessWidget {
  const RestaurantMap({
    super.key,
    required this.controller,
    required this.onMarkerTap,
    this.onReady,
    this.attributionAlignment = Alignment.bottomRight,
    this.attributionPadding = const EdgeInsets.all(Space.sm),
  });

  final MapController controller;
  final ValueChanged<Restaurant> onMarkerTap;
  final VoidCallback? onReady;

  /// 底图版权声明的位置（手机上避开底部列表面板）。
  final Alignment attributionAlignment;
  final EdgeInsets attributionPadding;

  static const LatLng initialCenter =
      LatLng(AppConfig.initialLat, AppConfig.initialLng);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final useDarkTiles = isDark && AppConfig.mapTileUrlDark.isNotEmpty;
    final tileUrl = useDarkTiles ? AppConfig.mapTileUrlDark : AppConfig.mapTileUrl;

    // 选中的标记最后绘制，保证在最上层。
    final restaurants = [...state.filtered]
      ..sort((a, b) {
        final aSelected = a.id == state.selectedId ? 1 : 0;
        final bSelected = b.id == state.selectedId ? 1 : 0;
        return aSelected.compareTo(bSelected);
      });

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: 15,
        minZoom: 12,
        maxZoom: 19,
        backgroundColor: scheme.surfaceContainer,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, _) => state.select(null),
        onMapReady: onReady,
      ),
      children: [
        // 瓦片地址在 env.json 里配置（见 lib/config.dart），默认 OSM 官方瓦片。
        // 暗色模式：配置了专用暗色地址就直接用，否则给普通瓦片加滤镜调暗。
        TileLayer(
          urlTemplate: tileUrl,
          retinaMode: tileUrl.contains('{r}') && RetinaMode.isHighDensity(context),
          userAgentPackageName: 'app.brokebites',
          maxNativeZoom: AppConfig.mapMaxNativeZoom,
          tileBuilder: !isDark
              ? null
              : useDarkTiles
                  ? _warmDarkTileBuilder
                  : _darkTileBuilder,
        ),
        MarkerLayer(
          markers: [
            for (final r in restaurants)
              Marker(
                key: ValueKey(r.id),
                point: r.location,
                width: 96,
                height: 44,
                alignment: Alignment.topCenter,
                child: _PriceMarker(
                  restaurant: r,
                  selected: r.id == state.selectedId,
                  favorite: state.isFavorite(r.id),
                  onTap: () => onMarkerTap(r),
                ),
              ),
          ],
        ),
        if (state.userLocation != null)
          MarkerLayer(
            markers: [
              Marker(
                point: state.userLocation!,
                width: 44,
                height: 44,
                child: const _UserLocationDot(),
              ),
            ],
          ),
        Align(
          alignment: attributionAlignment,
          child: Padding(
            padding: attributionPadding,
            child: const _MapAttribution(),
          ),
        ),
      ],
    );
  }
}

/// 价格气泡标记。有折扣的用淡陶土底；选中时加主色粗描边并放大（不整块填色）。
class _PriceMarker extends StatelessWidget {
  const _PriceMarker({
    required this.restaurant,
    required this.selected,
    required this.favorite,
    required this.onTap,
  });

  final Restaurant restaurant;
  final bool selected;
  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = context.brand;
    final deal = restaurant.hasDeal;

    final sel = SelectedStyle.of(context);
    final background = selected
        ? Color.alphaBlend(sel.background, scheme.surface)
        : deal
            ? Color.alphaBlend(sel.background, scheme.surface)
            : scheme.surface;
    final foreground = selected || deal ? sel.foreground : scheme.onSurface;
    final borderColor = selected
        ? sel.border
        : deal
            ? sel.border.withValues(alpha: 0.5)
            : scheme.outline.withValues(alpha: 0.6);

    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedScale(
        scale: selected ? 1.15 : 1,
        duration: Motion.normal,
        curve: Motion.emphasized,
        alignment: Alignment.bottomCenter,
        child: Pressable(
          onTap: onTap,
          borderRadius: Radii.pill,
          hoverScale: 1.08,
          pressScale: 0.92,
          showHoverOverlay: false,
          semanticLabel:
              tr('${restaurant.name}，人均 ${formatPriceShort(restaurant.pricePerPerson)}', '${restaurant.name}, about ${formatPriceShort(restaurant.pricePerPerson)} per person'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm + 2,
                  vertical: Space.xs + 1,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(
                    color: borderColor,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: Shadows.subtle(theme.brightness),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (favorite) ...[
                      Icon(
                        Icons.favorite,
                        size: 12,
                        color: brand.favorite,
                      ),
                      const SizedBox(width: Space.xxs + 1),
                    ],
                    Text(
                      formatPriceShort(restaurant.pricePerPerson),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              CustomPaint(
                size: const Size(10, 6),
                painter: _PointerPainter(selected ? sel.border : background),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 气泡下方的小三角。
class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => oldDelegate.color != color;
}

/// 我的位置：蓝点 + 向外扩散的光圈（缩放 + 透明度动画）。
class _UserLocationDot extends StatefulWidget {
  const _UserLocationDot();

  @override
  State<_UserLocationDot> createState() => _UserLocationDotState();
}

class _UserLocationDotState extends State<_UserLocationDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.brand.userLocation;
    final surface = Theme.of(context).colorScheme.surface;
    return Semantics(
      label: tr('我的位置', 'My location'),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ScaleTransition(
            scale: Tween<double>(begin: 0.4, end: 1).animate(_controller),
            child: FadeTransition(
              opacity: Tween<double>(begin: 0.5, end: 0).animate(_controller),
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const SizedBox.square(dimension: 44),
              ),
            ),
          ),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: surface, width: 3),
            ),
          ),
        ],
      ),
    );
  }
}

/// 底图版权声明：地图服务都要求在地图上署名，文字和链接在 env.json 里配置。
///
/// 没有用 flutter_map 自带的 RichAttributionWidget：它依赖旧版
/// package:flutter/material.dart 的 Material 组件，和 material_ui 混用会出问题。
class _MapAttribution extends StatelessWidget {
  const _MapAttribution();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w500,
      fontSize: 10,
    );

    Widget link(String label, String url) => Pressable(
          onTap: () => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank'),
          borderRadius: Radii.sm,
          hoverScale: 1,
          pressScale: 0.96,
          semanticLabel: label,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: Text(label, style: style),
          ),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.xs,
          vertical: Space.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            link(AppConfig.mapAttribution, AppConfig.mapAttributionUrl),
          ],
        ),
      ),
    );
  }
}

/// 暗色模式底图：反色后旋转色相 180°（保留水体、公园的颜色倾向），
/// 再整体压暗到和界面背景接近。只用一个颜色矩阵，GPU 处理，不影响帧率。
Widget _darkTileBuilder(BuildContext context, Widget tile, TileImage _) {
  const brightness = 0.78;
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix(<double>[
      0.574 * brightness, -1.430 * brightness, -0.144 * brightness, 0, 255 * brightness, //
      -0.426 * brightness, -0.430 * brightness, -0.144 * brightness, 0, 255 * brightness, //
      -0.426 * brightness, -1.430 * brightness, 0.856 * brightness, 0, 255 * brightness, //
      0, 0, 0, 1, 0,
    ]),
    child: tile,
  );
}

/// 暗色底图（MapTiler dark 偏冷蓝）：降低饱和度并往暖色偏，配合暖炭色界面。
const ColorFilter _warmDarkFilter = ColorFilter.matrix(<double>[
    0.4937, 0.5507, 0.0556, 0, 0, //
    0.1488, 0.8006, 0.0505, 0, 0, //
    0.128, 0.4306, 0.3015, 0, 0, //
    0, 0, 0, 1, 0,
]);

Widget _warmDarkTileBuilder(BuildContext context, Widget tile, TileImage _) =>
    ColorFiltered(colorFilter: _warmDarkFilter, child: tile);
