/// 运行时配置，通过 `--dart-define-from-file=env.json` 注入。
///
/// 密钥不写进代码仓库；`env.json` 已加入 .gitignore，模板见 `env.example.json`。
/// 两项都为空时，App 自动使用内置示例数据运行。
abstract final class AppConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase 的 publishable key（旧项目叫 anon key），可以公开放在前端。
  static const String supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// 地图瓦片地址。默认用 OSM 官方瓦片（只适合小流量），
  /// 用户多了以后在 env.json 里换成 MapTiler / Stadia 等服务，不用改代码。
  /// 支持 {z} {x} {y}，以及高清屏的 {r}（会替换成 @2x）。
  static const String mapTileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// 暗色模式专用的瓦片地址（选填）。不填时用 [mapTileUrl] 加滤镜调暗。
  static const String mapTileUrlDark = String.fromEnvironment('MAP_TILE_URL_DARK');

  /// 地图右下角的版权署名，换地图服务时按对方要求改。
  static const String mapAttribution = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: '© OpenStreetMap contributors',
  );

  static const String mapAttributionUrl = String.fromEnvironment(
    'MAP_ATTRIBUTION_URL',
    defaultValue: 'https://www.openstreetmap.org/copyright',
  );

  /// 瓦片服务支持的最大缩放级别。
  static const int mapMaxNativeZoom =
      int.fromEnvironment('MAP_MAX_NATIVE_ZOOM', defaultValue: 19);

  /// 推荐新店时"搜店名"用的地点搜索服务（Photon，基于 OpenStreetMap，免费无需密钥）。
  static const String placeSearchUrl = String.fromEnvironment(
    'PLACE_SEARCH_URL',
    defaultValue: 'https://photon.komoot.io/api/',
  );

  /// 项目开源地址，菜单里的"去 GitHub 点个 Star"。
  static const String githubUrl = 'https://github.com/WuYanZhao107/BrokeBites';

  /// 拿不到定位时的参考点：Melbourne Central 附近。
  static const double fallbackLat = -37.8102;
  static const double fallbackLng = 144.9628;

  /// 地图初始视野中心（还没定位时）：CBD 北侧与 Carlton 之间。
  static const double initialLat = -37.8060;
  static const double initialLng = 144.9640;
}
