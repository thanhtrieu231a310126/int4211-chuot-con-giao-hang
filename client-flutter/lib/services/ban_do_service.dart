import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class BanDoService {
  const BanDoService();

  Future<Position> viTriHienTai() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Bạn hãy bật dịch vụ vị trí rồi thử lại.');
    }
    var quyen = await Geolocator.checkPermission();
    if (quyen == LocationPermission.denied) {
      quyen = await Geolocator.requestPermission();
    }
    if (quyen == LocationPermission.deniedForever) {
      throw Exception(
        'Quyền vị trí đã bị khóa. Bạn có thể cấp lại trong cài đặt ứng dụng.',
      );
    }
    if (quyen != LocationPermission.whileInUse &&
        quyen != LocationPermission.always) {
      throw Exception(
        'Chưa được cấp quyền vị trí. Bạn vẫn có thể xem điểm giao.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Future<String> diaChiTaiDiem(LatLng diem) async {
    final ds = await Geocoding(locale: const Locale('vi', 'VN'))
        .placemarkFromCoordinates(diem.latitude, diem.longitude)
        .timeout(const Duration(seconds: 15));
    if (ds.isEmpty) return 'Chưa đối chiếu được địa chỉ tại điểm ghim';
    final p = ds.first;
    return [
      p.street,
      p.subLocality,
      p.locality,
      p.administrativeArea,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).toSet().join(', ');
  }

  bool get hoTroTimViTri =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // Phạm vi dự án là giao hàng nội thành TP.HCM. Chỉ thêm ngữ cảnh
  // tìm kiếm, không ghi lại địa chỉ đơn hoặc coi kết quả là tọa độ đã xác minh.
  static String diaChiTimKiem(String diaChi) {
    final diaChiGon = diaChi
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .join(', ');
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
    '/maps/search/',
    {'api': '1', 'query': diaChiTimKiem(diaChi)},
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

  Future<bool> moChiDuong(String diaChi) async {
    final q = diaChi.trim();
    if (q.isEmpty) throw const FormatException('Đơn chưa có địa chỉ');

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final ok = await const MethodChannel('chuotcon/maps')
            .invokeMethod<bool>('moGoogleMaps', {'query': q});
        if (ok == true) return true;
      } on PlatformException {
        /* Dùng trang Google Maps nếu ứng dụng không mở được. */
      } on MissingPluginException {
        /* Nền tảng không có bộ mở Maps. */
      }
    }
    return launchUrl(
      Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': q}),
      mode: LaunchMode.externalApplication,
    );
  }
}
