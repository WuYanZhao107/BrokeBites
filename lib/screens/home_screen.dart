import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/restaurant.dart';
import '../models/place.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/adaptive_panel.dart';
import '../widgets/app_menu.dart';
import '../widgets/common.dart';
import '../widgets/filter_bar.dart';
import '../widgets/glass.dart';
import '../widgets/map_controls.dart';
import '../widgets/restaurant_detail.dart';
import '../widgets/restaurant_map.dart';
import '../widgets/results_list.dart';
import '../widgets/search_field.dart';
import '../widgets/transit_panel.dart';
import '../l10n/lang.dart';

/// 首页：地图 + 列表 + 详情，按屏幕宽度切换三种布局。
///
/// - 手机（< 768）：全屏地图，顶部浮动搜索栏，底部可拖动的列表面板，详情用底部面板
/// - 平板（768–1279）：地图铺满，左侧 360px 玻璃面板浮在地图上，详情浮在面板右边
/// - 桌面（≥ 1280）：同上，面板 420px，详情面板更宽
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _autoLocated = false;
  bool _mobileLayout = true;
  double _panelWidth = 0;

  /// 监听区域筛选：选了某个区时，地图移到这个区的店。
  AppState? _state;
  String? _lastArea;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.read(context);
    if (!identical(state, _state)) {
      _state?.removeListener(_onStateChanged);
      _state = state..addListener(_onStateChanged);
      _lastArea = state.area;
    }
  }

  @override
  void dispose() {
    _state?.removeListener(_onStateChanged);
    _mapController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    final state = _state!;
    if (state.area == _lastArea) return;
    _lastArea = state.area;
    if (state.area != null) {
      _fitTo([for (final r in state.filtered) r.location]);
    }
  }

  /// 地图准备好后自动定位一次：定位成功且在墨尔本，就把地图移到用户附近。
  /// 用户拒绝定位时不提示，地图停在市中心。
  void _onMapReady() {
    _mapReady = true;
    if (_autoLocated) return;
    _autoLocated = true;
    unawaited(_locateOnStart());
  }

  Future<void> _locateOnStart() async {
    final state = AppScope.read(context);
    if (state.userLocation == null && await state.locate() != null) return;
    final location = state.userLocation;
    if (!mounted || location == null || !PlaceResult.inMelbourne(location)) return;
    _moveTo(location, minZoom: 15);
  }

  /// 把地图缩放到能看到所有 [points]，避开手机上的顶栏和底部列表。
  void _fitTo(List<LatLng> points) {
    if (!_mapReady || points.isEmpty) return;
    if (points.length == 1) {
      _moveTo(points.single, minZoom: 15);
      return;
    }
    final top = MediaQuery.paddingOf(context).top;
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: _mobileLayout
            ? EdgeInsets.fromLTRB(40, top + 170, 40, 320)
            : EdgeInsets.fromLTRB(_panelWidth + 64, 64, 64, 64),
        maxZoom: 16,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 交互
  // ---------------------------------------------------------------------------

  void _moveTo(LatLng point, {double minZoom = 16}) {
    if (!_mapReady) return;
    final zoom = math.max(_mapController.camera.zoom, minZoom);
    _mapController.move(point, zoom);
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + delta);
  }

  /// 选中一家店：地图移过去；手机上同时打开详情面板。
  void _open(Restaurant restaurant, {required bool asSheet}) {
    AppScope.read(context).select(restaurant.id);
    _moveTo(restaurant.location);
    if (asSheet) _openDetailSheet(restaurant);
  }

  Future<void> _openDetailSheet(Restaurant restaurant) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      showDragHandle: false,
      barrierColor: Colors.black.withValues(alpha: 0.12),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, controller) => GlassSheet(
          expand: true,
          child: RestaurantDetail(
            restaurantId: restaurant.id,
            scrollController: controller,
          ),
        ),
      ),
    );
    if (!mounted) return;
    AppScope.read(context).select(null);
  }

  Future<void> _locate() async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final error = await state.locate();
    if (!mounted) return;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else if (state.userLocation != null) {
      _moveTo(state.userLocation!, minZoom: 15);
    }
  }

  void _openTransit() {
    final state = AppScope.read(context);
    final usingMap = state.userLocation == null && _mapReady;
    final at = state.userLocation ??
        (_mapReady ? _mapController.camera.center : state.referencePoint);
    showAdaptivePanel<void>(
      context,
      builder: (_) => TransitPanel(
        repository: state.transitRepository,
        at: at,
        subtitle: usingMap ? tr('地图中心附近', 'Near map centre') : tr('你的位置附近', 'Near you'),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 布局
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize.fromWidth(MediaQuery.sizeOf(context).width);
    _mobileLayout = size == ScreenSize.mobile;
    _panelWidth = switch (size) {
      ScreenSize.mobile => 0,
      ScreenSize.tablet => 360,
      ScreenSize.desktop => 420,
    };

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            AppScope.read(context).select(null),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: switch (size) {
            ScreenSize.mobile => _buildMobile(context),
            ScreenSize.tablet => _buildWide(context, panelWidth: 360),
            ScreenSize.desktop => _buildWide(context, panelWidth: 420),
          },
        ),
      ),
    );
  }

  Widget _map({required bool mobile}) => RestaurantMap(
        controller: _mapController,
        onReady: _onMapReady,
        onMarkerTap: (r) => _open(r, asSheet: mobile),
        // 手机上底部有列表面板，版权声明放到左上角筛选栏下方
        attributionAlignment:
            mobile ? Alignment.topLeft : Alignment.bottomRight,
        attributionPadding: mobile
            ? EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + 128,
                left: Space.md,
              )
            : const EdgeInsets.all(Space.sm),
      );

  Widget _controls() => MapControls(
        onZoomIn: () => _zoomBy(1),
        onZoomOut: () => _zoomBy(-1),
        onLocate: _locate,
        onTransit: _openTransit,
      );

  Widget _buildWide(BuildContext context, {required double panelWidth}) {
    final state = AppScope.of(context);
    final selected = state.selected;
    final detailWidth = panelWidth == 420 ? 400.0 : 360.0;
    const gap = Space.lg;

    // 地图铺满，列表面板和详情都是浮在地图上的玻璃卡片
    return Stack(
      children: [
        Positioned.fill(child: _map(mobile: false)),
        Positioned(top: gap, right: gap, child: _controls()),
        Positioned(
          top: gap,
          bottom: gap,
          left: gap,
          width: panelWidth,
          child: Glass(
            level: GlassLevel.strong,
            borderRadius: BorderRadius.circular(30),
            child: _SidePanel(onOpen: (r) => _open(r, asSheet: false)),
          ),
        ),
        Positioned(
          top: gap,
          bottom: gap,
          left: gap * 2 + panelWidth,
          width: detailWidth,
          child: AnimatedSwitcher(
            duration: Motion.normal,
            switchInCurve: Motion.curve,
            switchOutCurve: Curves.easeIn,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(-0.06, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: selected == null
                ? const SizedBox.shrink(key: ValueKey('none'))
                : _DetailCard(
                    key: ValueKey(selected.id),
                    restaurantId: selected.id,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        Positioned.fill(child: _map(mobile: true)),
        // 顶部：浮动搜索栏 + 筛选
        Positioned(
          top: topInset + Space.md,
          left: Space.md,
          right: Space.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 玻璃搜索胶囊 + 三个玻璃圆按钮
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: Glass(
                        borderRadius: BorderRadius.circular(Radii.pill),
                        padding: const EdgeInsets.only(left: Space.sm),
                        child: const Row(
                          children: [
                            BrandMark(size: 36),
                            SizedBox(width: Space.xs),
                            Expanded(
                              child: SearchField(dense: true, onGlass: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  const GlassCircle(size: 52, child: LanguageToggleButton()),
                  const SizedBox(width: Space.sm),
                  // 手机上主题切换放进「更多」菜单，给搜索框留出空间
                  const GlassCircle(
                    size: 52,
                    child: AppMenuButton(includeTheme: true),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              const FilterBar(elevated: true),
            ],
          ),
        ),
        Positioned(
          top: topInset + 132,
          right: Space.md,
          child: _controls(),
        ),
        // 底部：可拖动的列表面板
        DraggableScrollableSheet(
          initialChildSize: 0.36,
          minChildSize: 0.14,
          maxChildSize: 0.92,
          snap: true,
          snapSizes: const [0.36],
          builder: (context, controller) => Glass(
            level: GlassLevel.strong,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(Radii.xl),
            ),
            child: ResultsList(
                controller: controller,
                onOpen: (r) => _open(r, asSheet: true),
                leading: const [
                  SliverToBoxAdapter(child: Grabber()),
                  SliverToBoxAdapter(
                    child: ResultsHeader(
                      padding: EdgeInsets.fromLTRB(
                        Space.lg,
                        Space.xs,
                        Space.lg,
                        0,
                      ),
                    ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 平板/桌面左侧面板：品牌、搜索、筛选、列表。
class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.onOpen});

  final ValueChanged<Restaurant> onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.xl,
            Space.xl,
            Space.md,
            Space.lg,
          ),
          child: Row(
            children: [
              const BrandMark(),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BrokeBites', style: textTheme.titleLarge),
                    Text(tr('墨尔本穷鬼地图', 'Cheap eats around Melbourne'), style: textTheme.bodySmall),
                  ],
                ),
              ),
              const LanguageToggleButton(),
              const ThemeToggleButton(),
              const AppMenuButton(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: DecoratedBox(
            decoration: GlassTile.decoration(
              context,
              radius: Radii.pill,
              shadow: false,
            ),
            child: const SearchField(dense: true, onGlass: true),
          ),
        ),
        const SizedBox(height: Space.sm),
        const FilterBar(
          wrap: true,
          padding: EdgeInsets.symmetric(horizontal: Space.xl),
        ),
        const SizedBox(height: Space.xs),
        Expanded(
          child: ResultsList(
            onOpen: onOpen,
            horizontalPadding: Space.xl,
            leading: const [
              SliverToBoxAdapter(
                child: ResultsHeader(
                  padding: EdgeInsets.fromLTRB(
                    Space.xl,
                    Space.lg,
                    Space.xl,
                    0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 浮在地图上的详情卡片。
class _DetailCard extends StatelessWidget {
  const _DetailCard({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context) {
    return Glass(
      level: GlassLevel.strong,
      borderRadius: BorderRadius.circular(26),
      child: RestaurantDetail(
        restaurantId: restaurantId,
        onClose: () => AppScope.read(context).select(null),
      ),
    );
  }
}
