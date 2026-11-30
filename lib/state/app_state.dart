import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/app_exception.dart';
import '../data/location_service.dart';
import '../data/preferences_store.dart';
import '../data/restaurant_repository.dart';
import '../data/transit_repository.dart';
import '../models/restaurant.dart';
import '../models/review.dart';
import '../utils/geo.dart';
import '../l10n/lang.dart';

enum LoadStatus { loading, ready, error }

enum LocationStatus { idle, locating, granted, failed }

enum SortMode {
  distance('最近', 'Nearest', Icons.near_me_outlined),
  price('最便宜', 'Cheapest', Icons.savings_outlined),
  rating('好评', 'Top rated', Icons.star_outline);

  const SortMode(this._zh, this._en, this.icon);

  final String _zh;
  final String _en;

  String get label => tr(_zh, _en);
  final IconData icon;
}

/// 全局状态：店铺数据、筛选条件、收藏、定位、选中项、主题模式。
///
/// 体量很小，用一个 [ChangeNotifier] 足够，不引入额外的状态管理库。
class AppState extends ChangeNotifier {
  AppState({
    RestaurantRepository? restaurantRepository,
    TransitRepository? transitRepository,
    PreferencesStore? preferences,
    LocationService? locationService,
  })  : restaurantRepository = restaurantRepository ?? RestaurantRepository(),
        transitRepository = transitRepository ?? TransitRepository(),
        _preferences = preferences ?? PreferencesStore(),
        _locationService = locationService ?? LocationService();

  final RestaurantRepository restaurantRepository;
  final TransitRepository transitRepository;
  final PreferencesStore _preferences;
  final LocationService _locationService;

  /// 列表每页显示的数量（滚动到底自动加载下一页）。
  static const int pageSize = 10;

  static const LatLng cityCentre =
      LatLng(AppConfig.fallbackLat, AppConfig.fallbackLng);

  /// 主题模式单独用 ValueNotifier，切换时只重建 MaterialApp，不影响其他状态。
  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);

  /// 界面语言。切换时整个界面重建（见 app.dart）。
  final ValueNotifier<AppLang> lang = ValueNotifier(L10n.current);

  // ---- 数据 ----
  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  List<Restaurant> _all = const [];
  List<Restaurant> _filtered = const [];
  Map<String, double> _distances = const {};
  Map<String, RatingSummary> _ratings = const {};

  // ---- 筛选 ----
  String _query = '';
  PriceFilter _price = PriceFilter.any;
  DistanceFilter _distance = DistanceFilter.any;
  final Set<Cuisine> _cuisines = {};
  String? _area;
  List<String> _areas = const [];
  bool _dealsOnly = false;
  bool _studentOnly = false;
  bool _openNow = false;
  bool _favoritesOnly = false;
  SortMode _sort = SortMode.distance;

  // ---- 其他 ----
  final Set<String> _favorites = {};
  LatLng? _userLocation;
  LocationStatus _locationStatus = LocationStatus.idle;
  String? _selectedId;
  int _visibleCount = pageSize;
  DateTime _now = DateTime.now();
  Timer? _clock;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get usesDemoData => restaurantRepository.usesDemoData;

  String get query => _query;
  PriceFilter get price => _price;
  Set<Cuisine> get cuisines => Set.unmodifiable(_cuisines);
  DistanceFilter get distance => _distance;
  String? get area => _area;

  /// 数据里出现过的所有区域，CBD、Carlton 在前。
  List<String> get areas => _areas;
  bool get dealsOnly => _dealsOnly;
  bool get studentOnly => _studentOnly;
  bool get openNow => _openNow;
  bool get favoritesOnly => _favoritesOnly;
  SortMode get sort => _sort;

  LatLng? get userLocation => _userLocation;
  LocationStatus get locationStatus => _locationStatus;

  /// 计算距离的参考点：有定位用定位，否则用市中心。
  LatLng get referencePoint => _userLocation ?? cityCentre;

  /// 当前时间，每分钟刷新一次，用于计算"营业中"。
  DateTime get now => _now;

  /// 地图上显示全部筛选结果。
  List<Restaurant> get filtered => _filtered;

  /// 列表按页显示。
  List<Restaurant> get visible =>
      _filtered.take(_visibleCount).toList(growable: false);
  bool get hasMore => _visibleCount < _filtered.length;

  String? get selectedId => _selectedId;
  Restaurant? get selected => byId(_selectedId);

  Restaurant? byId(String? id) =>
      id == null ? null : _all.where((r) => r.id == id).firstOrNull;

  double distanceTo(Restaurant r) =>
      _distances[r.id] ?? distanceMeters(referencePoint, r.location);

  bool isFavorite(String id) => _favorites.contains(id);

  /// 平均分；还没有点评时为 null。
  RatingSummary? ratingOf(String id) => _ratings[id];

  /// 已启用的筛选条件数量（不含搜索词）。
  int get activeFilterCount => [
        _price != PriceFilter.any,
        _distance != DistanceFilter.any,
        _cuisines.isNotEmpty,
        _area != null,
        _dealsOnly,
        _studentOnly,
        _openNow,
        _favoritesOnly,
      ].where((active) => active).length;

  // ---------------------------------------------------------------------------
  // 生命周期
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    // 先按系统语言显示，读到保存的选择后再改
    _applyLang(AppLang.system);
    _applyLang(await _orDefault(_preferences.loadLang, null) ?? AppLang.system);
    themeMode.value =
        await _orDefault(_preferences.loadThemeMode, ThemeMode.system);
    _favorites.addAll(await _orDefault(_preferences.loadFavorites, <String>{}));
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      _now = DateTime.now();
      _recompute();
    });
    await load();
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final ratings = _orDefault(
        restaurantRepository.fetchRatings,
        const <String, RatingSummary>{},
      );
      _all = await restaurantRepository.fetchAll();
      _areas = List.unmodifiable(
        {for (final r in _all) r.area}.toList()..sort(Areas.compare),
      );
      _ratings = await ratings;
      _status = LoadStatus.ready;
    } on AppException catch (e) {
      _status = LoadStatus.error;
      _errorMessage = e.message;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = tr('数据好像出了点问题，稍后再试', 'Something went wrong with the data. Please try again later');
    }
    _recompute(resetPage: true);
  }

  @override
  void dispose() {
    _clock?.cancel();
    themeMode.dispose();
    lang.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 筛选与排序
  // ---------------------------------------------------------------------------

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _recompute(resetPage: true);
  }

  void setPrice(PriceFilter value) {
    _price = value;
    _recompute(resetPage: true);
  }

  void toggleCuisine(Cuisine cuisine) {
    if (!_cuisines.remove(cuisine)) _cuisines.add(cuisine);
    _recompute(resetPage: true);
  }

  void clearCuisines() {
    _cuisines.clear();
    _recompute(resetPage: true);
  }

  void setDistance(DistanceFilter value) {
    _distance = value;
    _recompute(resetPage: true);
    // 按距离筛选时顺便请求定位，否则只能以市中心为准
    if (value != DistanceFilter.any &&
        _userLocation == null &&
        _locationStatus != LocationStatus.locating) {
      unawaited(locate());
    }
  }

  void setArea(String? value) {
    _area = value;
    _recompute(resetPage: true);
  }

  void toggleDealsOnly() {
    _dealsOnly = !_dealsOnly;
    _recompute(resetPage: true);
  }

  void toggleStudentOnly() {
    _studentOnly = !_studentOnly;
    _recompute(resetPage: true);
  }

  void toggleOpenNow() {
    _openNow = !_openNow;
    _recompute(resetPage: true);
  }

  void toggleFavoritesOnly() {
    _favoritesOnly = !_favoritesOnly;
    _recompute(resetPage: true);
  }

  void setSort(SortMode value) {
    _sort = value;
    _recompute(resetPage: true);
  }

  void clearFilters() {
    _price = PriceFilter.any;
    _distance = DistanceFilter.any;
    _cuisines.clear();
    _area = null;
    _dealsOnly = false;
    _studentOnly = false;
    _openNow = false;
    _favoritesOnly = false;
    _recompute(resetPage: true);
  }

  /// 发完点评后刷新平均分。
  Future<void> refreshRatings() async {
    _ratings = await _orDefault(restaurantRepository.fetchRatings, _ratings);
    _recompute();
  }

  void loadMore() {
    if (!hasMore) return;
    _visibleCount += pageSize;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 选中、收藏、定位、主题
  // ---------------------------------------------------------------------------

  void select(String? id) {
    if (_selectedId == id) return;
    _selectedId = id;
    notifyListeners();
  }

  void toggleFavorite(String id) {
    if (!_favorites.remove(id)) _favorites.add(id);
    unawaited(
      _orDefault<void>(() => _preferences.saveFavorites(_favorites), null),
    );
    if (_favoritesOnly) {
      _recompute();
    } else {
      notifyListeners();
    }
  }

  /// 请求定位。成功返回 null，失败返回给用户看的提示。
  Future<String?> locate() async {
    _locationStatus = LocationStatus.locating;
    notifyListeners();
    try {
      _userLocation = await _locationService.current();
      _locationStatus = LocationStatus.granted;
      _recompute();
      return null;
    } on AppException catch (e) {
      _locationStatus = LocationStatus.failed;
      notifyListeners();
      return e.message;
    }
  }

  /// 中文 ⇄ English。
  void toggleLang() {
    final next = L10n.isEn ? AppLang.zh : AppLang.en;
    _applyLang(next);
    unawaited(_orDefault<void>(() => _preferences.saveLang(next), null));
  }

  void _applyLang(AppLang value) {
    L10n.current = value;
    lang.value = value;
  }

  /// 主题按 跟随系统 → 亮色 → 暗色 循环切换。
  void cycleThemeMode() {
    final next = switch (themeMode.value) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    themeMode.value = next;
    unawaited(_orDefault<void>(() => _preferences.saveThemeMode(next), null));
  }

  // ---------------------------------------------------------------------------
  // 内部
  // ---------------------------------------------------------------------------

  void _recompute({bool resetPage = false}) {
    final origin = referencePoint;
    _distances = {
      for (final r in _all) r.id: distanceMeters(origin, r.location),
    };

    final keyword = _query.trim().toLowerCase();
    final maxPrice = _price.maxPrice;
    final maxMeters = _distance.maxMeters;

    final result = _all.where((r) {
      if (maxPrice != null && r.pricePerPerson > maxPrice) return false;
      if (maxMeters != null && _distances[r.id]! > maxMeters) return false;
      if (_cuisines.isNotEmpty && !_cuisines.contains(r.cuisine)) return false;
      if (_area != null && r.area != _area) return false;
      if (_dealsOnly && !r.hasDeal) return false;
      if (_studentOnly && !r.hasStudentDeal) return false;
      if (_favoritesOnly && !_favorites.contains(r.id)) return false;
      if (_openNow && !r.statusAt(_now).isOpen) return false;
      if (keyword.isNotEmpty && !r.searchText.contains(keyword)) return false;
      return true;
    }).toList();

    int byDistance(Restaurant a, Restaurant b) =>
        _distances[a.id]!.compareTo(_distances[b.id]!);
    int byPrice(Restaurant a, Restaurant b) =>
        a.pricePerPerson.compareTo(b.pricePerPerson);
    // 分高的在前；同分时点评多的在前；没有点评的排最后
    int byRating(Restaurant a, Restaurant b) {
      final ra = _ratings[a.id];
      final rb = _ratings[b.id];
      if (ra == null || rb == null) {
        return (ra == null ? 1 : 0).compareTo(rb == null ? 1 : 0);
      }
      final byAverage = rb.average.compareTo(ra.average);
      return byAverage != 0 ? byAverage : rb.count.compareTo(ra.count);
    }

    result.sort((a, b) {
      final primary = switch (_sort) {
        SortMode.distance => byDistance(a, b),
        SortMode.price => byPrice(a, b),
        SortMode.rating => byRating(a, b),
      };
      if (primary != 0) return primary;
      return _sort == SortMode.distance ? byPrice(a, b) : byDistance(a, b);
    });

    _filtered = List.unmodifiable(result);
    if (resetPage) _visibleCount = pageSize;
    notifyListeners();
  }

  /// 本地存储失败（比如浏览器隐私模式）时不影响主流程。
  static Future<T> _orDefault<T>(
    Future<T> Function() action,
    T fallback,
  ) async {
    try {
      return await action();
    } catch (_) {
      return fallback;
    }
  }
}
