import 'dart:async';
import 'dart:convert';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/screens/ban_do_don_screen.dart';
import 'package:app_client/screens/chi_tiet_don_screen.dart';
import 'package:app_client/services/ban_do_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

const don = DonHang(
  id: 27,
  maDon: 'MAP027',
  tenNguoiNhan: 'Người nhận kiểm thử',
  diaChi: '64 Lê Thánh Tôn, Phường Bến Thành, Quận 1',
  trangThai: 'DANG_GIAO',
  tienCod: 245000,
);

class DichVuGia extends BanDoService {
  bool loiViTri = false;
  @override
  Future<String> diaChiTaiDiem(LatLng diem) async => '64 Lê Thánh Tôn';

  @override
  Future<Position> viTriHienTai() async {
    if (loiViTri) throw Exception('Chưa được cấp quyền vị trí');
    return Position(
      latitude: 10.78,
      longitude: 106.70,
      timestamp: DateTime(2026),
      accuracy: 15,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  final bool hoTroTimViTri;
  int soLanTim = 0;
  int soLanMo = 0;
  String? diaChiDaMo;
  Future<LatLng?> Function() tim = () async => const LatLng(10.776, 106.701);
  Future<bool> Function() mo = () async => true;

  DichVuGia({this.hoTroTimViTri = false});

  @override
  TileProvider taoNguonNen() => NguonNenGia();

  @override
  Future<LatLng?> timViTri(String diaChi) {
    soLanTim++;
    return tim();
  }

  @override
  Future<bool> moChiDuong(String diaChi) {
    soLanMo++;
    diaChiDaMo = diaChi;
    return mo();
  }
}

// Ảnh một điểm chỉ dùng trong test; không tải tile thật hoặc giả lập dữ liệu app.
class NguonNenGia extends TileProvider {
  final anh = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) => anh;
}

void main() {
  Future<void> moMan(
    WidgetTester tester,
    DichVuGia dichVu, {
    DonHang donXem = don,
  }) => tester.pumpWidget(
    MaterialApp(
      home: BanDoDonScreen(don: donXem, dichVu: dichVu),
    ),
  );

  test('Link Maps mã hóa đúng địa chỉ, chỉ gửi địa chỉ, không gửi dữ liệu người nhận', () {
    const diaChi = '12 Lê Lợi & Nguyễn Huệ, Quận 1';
    final uri = BanDoService.linkChiDuong(diaChi);
    expect(uri.scheme, 'https');
    expect(uri.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(uri.queryParameters, {
      'api': '1',
      'destination': '$diaChi, Thành phố Hồ Chí Minh, Việt Nam',
    });
    expect(() => BanDoService.linkChiDuong('  '), throwsFormatException);
    expect(
      BanDoService.diaChiTimKiem('12 Lê Lợi, TP.HCM'),
      '12 Lê Lợi, TP.HCM, Việt Nam',
    );
  });

  testWidgets('Thiết bị chưa hỗ trợ tìm vị trí vẫn mở chỉ đường đúng đơn', (
    tester,
  ) async {
    final dichVu = DichVuGia();
    await moMan(tester, dichVu);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Thiết bị này chưa hỗ trợ tìm vị trí'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
    expect(dichVu.soLanTim, 0);
    await tester.tap(find.text('Chỉ đường bằng Google Maps'));
    await tester.pumpAndSettle();
    expect(dichVu.diaChiDaMo, don.diaChi);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Địa chỉ trống khóa chỉ đường và không tìm tọa độ', (
    tester,
  ) async {
    final dichVu = DichVuGia(hoTroTimViTri: true);
    await moMan(
      tester,
      dichVu,
      donXem: const DonHang(
        maDon: 'TRONG',
        tenNguoiNhan: '',
        diaChi: ' ',
        trangThai: 'DA_GAN',
        tienCod: 0,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('liên hệ người điều phối'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(dichVu.soLanTim, 0);
  });

  testWidgets('Lỗi mở Maps hiện hướng dẫn, nút được bật lại', (tester) async {
    final dichVu = DichVuGia()..mo = () async => false;
    await moMan(tester, dichVu);
    await tester.tap(find.text('Chỉ đường bằng Google Maps'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa mở được Google Maps.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('Đang mở khóa gửi trùng, rời màn khi đang chờ không gây lỗi', (
    tester,
  ) async {
    final choMo = Completer<bool>();
    final dichVu = DichVuGia()..mo = () => choMo.future;
    await moMan(tester, dichVu);
    await tester.tap(find.text('Chỉ đường bằng Google Maps'));
    await tester.pump();
    expect(find.text('Đang mở…'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(dichVu.soLanMo, 1);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    choMo.complete(false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tìm vị trí lỗi và rỗng đều cho thử lại, không đặt điểm giả', (
    tester,
  ) async {
    final dichVu = DichVuGia(hoTroTimViTri: true)
      ..tim = () async => throw PlatformException(code: 'IO_ERROR');
    await moMan(tester, dichVu);
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa tìm được vị trí'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    dichVu.tim = () async => null;
    await tester.tap(find.text('Tìm lại vị trí'));
    await tester.pumpAndSettle();
    expect(dichVu.soLanTim, 2);
    expect(find.textContaining('Chưa tìm được vị trí'), findsOneWidget);
  });

  testWidgets(
    'OpenStreetMap không cần key, đúng tọa độ/marker/ghi nguồn và phóng to được',
    (tester) async {
      final dichVu = DichVuGia(hoTroTimViTri: true);
      await moMan(tester, dichVu);
      await tester.pumpAndSettle();
      final banDo = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(banDo.options.initialCenter, const LatLng(10.776, 106.701));
      final marker = tester
          .widget<MarkerLayer>(find.byType(MarkerLayer))
          .markers
          .single;
      expect(marker.point, const LatLng(10.776, 106.701));
      expect(
        find.textContaining('OpenStreetMap contributors', findRichText: true),
        findsOneWidget,
      );
      final nen = tester.widget<TileLayer>(find.byType(TileLayer));
      expect(nen.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
      expect(
        nen.tileProvider.headers['User-Agent'],
        contains('com.chuotcon.app_client'),
      );
      expect(nen.panBuffer, 0);
      await tester.ensureVisible(find.byTooltip('Phóng to bản đồ'));
      await tester.tap(find.byTooltip('Phóng to bản đồ'));
      await tester.pumpAndSettle();
      expect(banDo.mapController!.camera.zoom, 17);
      await tester.ensureVisible(find.text('Vị trí của tôi'));
      await tester.tap(find.text('Vị trí của tôi'));
      await tester.pumpAndSettle();
      expect(banDo.mapController!.camera.center, const LatLng(10.78, 106.70));
      expect(
        tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.length,
        2,
      );
      await tester.tap(find.text('Về điểm giao'));
      await tester.pumpAndSettle();
      expect(banDo.mapController!.camera.center, const LatLng(10.776, 106.701));
      dichVu.loiViTri = true;
      await tester.tap(find.text('Vị trí của tôi'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa được cấp quyền vị trí'), findsOneWidget);
      expect(banDo.mapController!.camera.center, const LatLng(10.776, 106.701));
      expect(find.textContaining('Vị trí gợi ý từ địa chỉ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Màn nhỏ cuộn được và điều hướng từ chi tiết đúng đơn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: ChiTietDonScreen(don: don, tenTrangThai: 'Đang giao'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Xem bản đồ giao hàng'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('Xem bản đồ giao hàng')),
      alignment: 0.2,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem bản đồ giao hàng'));
    await tester.pumpAndSettle();
    expect(find.byType(BanDoDonScreen), findsOneWidget);
    expect(find.text('Đơn MAP027'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChiTietDonScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
