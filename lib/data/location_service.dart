import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'app_exception.dart';
import '../l10n/lang.dart';

/// 获取用户当前位置。网页端需要 HTTPS（本地 localhost 除外）才能定位。
class LocationService {
  Future<LatLng> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw AppException(tr('定位服务没开，先在系统设置里打开定位', 'Location services are off. Turn them on in your system settings.'));
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw AppException(tr('没有定位权限，距离会以市中心为参考', 'No location permission, so distances are measured from the city centre'));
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
      throw AppException(tr('暂时定位不到，稍后再试', 'Could not get your location. Please try again later'));
    }
  }
}
