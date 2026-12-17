import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class BanDoService {
  const BanDoService();

  TileProvider taoNguonNen() => NetworkTileProvider(
    cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
      maxCacheSize: 100 * 1024 * 1024,
    ),
  );

  bool get hoTroTimViTri =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // Phạm vi dự án là giao hàng nội thành TP.HCM. Chỉ thêm ngữ cảnh
  // tìm kiếm, không ghi lại địa chỉ đơn hoặc coi kết quả là tọa độ đã xác minh.
  static String diaChiTimKiem(String diaChi) {
    final diaChiGon = diaChi.trim();
    if (diaChiGon.isEmpty) throw const FormatException('Đơn chưa có địa chỉ');
    final thuong = diaChiGon.toLowerCase();
    final coThanhPho =
        thuong.contains('hồ chí minh') ||
        thuong.contains('ho chi minh') ||
        thuong.contains('hcm');
    return '$diaChiGon${coThanhPho ? '' : ', Thành phố Hồ Chí Minh'}, Việt Nam';
  }

  static Uri linkChiDuong(String diaChi) => Uri.https(
    'www.google.com',
    '/maps/dir/',
    {'api': '1', 'destination': diaChiTimKiem(diaChi)},
  );

  Future<LatLng?> timViTri(String diaChi) async {
    final ketQua = await Geocoding(locale: const Locale('vi', 'VN'))
        .locationFromAddress(diaChiTimKiem(diaChi))
        .timeout(const Duration(seconds: 20));
    for (final viTri in ketQua) {
      if (viTri.latitude.isFinite &&
          viTri.longitude.isFinite &&
          viTri.latitude.abs() <= 90 &&
          viTri.longitude.abs() <= 180) {
        return LatLng(viTri.latitude, viTri.longitude);
      }
    }
    return null;
  }

  Future<bool> moChiDuong(String diaChi) =>
      launchUrl(linkChiDuong(diaChi), mode: LaunchMode.externalApplication);
}
