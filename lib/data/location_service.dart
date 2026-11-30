import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'app_exception.dart';

/// 获取用户当前位置。网页端需要 HTTPS（本地 localhost 除外）才能定位。
class LocationService {
  Future<LatLng> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AppException('定位服务没开，先在系统设置里打开定位');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const AppException('没有定位权限，距离会以市中心为参考');
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      throw const AppException('暂时定位不到，稍后再试');
    }
  }
}
