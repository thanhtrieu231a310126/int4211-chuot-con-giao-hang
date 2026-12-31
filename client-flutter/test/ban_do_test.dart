import 'dart:async';
import 'dart:convert';

import 'package:app_client/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/screens/ban_do_don_screen.dart';
import 'package:app_client/screens/chi_tiet_don_screen.dart';
import 'package:app_client/services/ban_do_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

const don = DonHang(
  id: 27,
  maDon: 'MAP027',
  tenNguoiNhan: 'Người nhận kiểm thử',
  diaChi: '64 Lê Thánh Tôn, Phường Bến Thành, Quận 1',
  trangThai: 'DANG_GIAO',
  tienCod: 245000,
);

class DichVuGia extends BanDoService {
  @override
  final bool hoTroTimViTri;
  int soLanTim = 0;
  int soLanMo = 0;
  String? diaChiDaMo;
  Future<LatLng?> Function() tim = () async => const LatLng(10.776, 106.701);
  Future<bool> Function() mo = () async => true;

  DichVuGia({this.hoTroTimViTri = false});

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
    expect(uri.path, '/maps/search/');
    expect(uri.queryParameters, {
      'api': '1',
      'query': '$diaChi, Thành phố Hồ Chí Minh, Việt Nam',
    });
    expect(() => BanDoService.linkChiDuong('  '), throwsFormatException);
    expect(
      BanDoService.diaChiTimKiem('12 Lê Lợi, TP.HCM'),
      '12 Lê Lợi, TP.HCM, Việt Nam',
    );
  });

  testWidgets('Hủy tìm không mở Maps; sửa câu tìm chỉ gửi khi xác nhận', (
    tester,
  ) async {
    final dichVu = DichVuGia();
    await moMan(tester, dichVu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tìm địa chỉ trên Google Maps'));
    await tester.pumpAndSettle();
    expect(dichVu.soLanMo, 0);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(dichVu.soLanMo, 0);
    await tester.tap(find.text('Tìm địa chỉ trên Google Maps'));
    await tester.pumpAndSettle();
    const query = '35 Nguyễn Du, Hồ Chí Minh, Việt Nam';
    await tester.enterText(find.byType(TextField), query);
    await tester.tap(find.text('Mở Google Maps'));
    await tester.pumpAndSettle();
    expect(dichVu.soLanMo, 1);
    expect(dichVu.diaChiDaMo, query);
    expect(don.diaChi, '64 Lê Thánh Tôn, Phường Bến Thành, Quận 1');
  });

  test('Android gửi nguyên câu tìm đã xác nhận qua kênh Maps', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const channel = MethodChannel('chuotcon/maps');
    MethodCall? received;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return true;
    });
    try {
      const query = '35 Nguyễn Du, Phường Bến Nghé, Quận 1';
      expect(await const BanDoService().moChiDuong(query), true);
      expect(received!.method, 'moGoogleMaps');
      expect(received!.arguments, {'query': query});
      await expectLater(
        const BanDoService().moChiDuong(' '),
        throwsFormatException,
      );
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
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
    expect(find.text('Bản đồ vector · OpenStreetMap'), findsNothing);
    expect(dichVu.soLanTim, 0);
    await tester.tap(find.text('Tìm địa chỉ trên Google Maps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở Google Maps'));
    await tester.pumpAndSettle();
    expect(
      dichVu.diaChiDaMo,
      '64 Lê Thánh Tôn, Phường Bến Thành, Quận 1, Thành phố Hồ Chí Minh, Việt Nam',
    );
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
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Tìm địa chỉ trên Google Maps'),
          )
          .onPressed,
      isNull,
    );
    expect(dichVu.soLanTim, 0);
  });

  testWidgets('Lỗi mở Maps hiện hướng dẫn, nút được bật lại', (tester) async {
    final dichVu = DichVuGia()..mo = () async => false;
    await moMan(tester, dichVu);
    await tester.tap(find.text('Tìm địa chỉ trên Google Maps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở Google Maps'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa mở được Google Maps.'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Tìm địa chỉ trên Google Maps'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('Đang mở khóa gửi trùng, rời màn khi đang chờ không gây lỗi', (
    tester,
  ) async {
    final choMo = Completer<bool>();
    final dichVu = DichVuGia()..mo = () => choMo.future;
    await moMan(tester, dichVu);
    await tester.tap(find.text('Tìm địa chỉ trên Google Maps'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở Google Maps'));
    await tester.pump();
    expect(find.text('Đang mở…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Đang mở…'))
          .onPressed,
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
    expect(find.text('Bản đồ vector · OpenStreetMap'), findsNothing);
    dichVu.tim = () async => null;
    await tester.tap(find.text('Tìm lại vị trí'));
    await tester.pumpAndSettle();
    expect(dichVu.soLanTim, 2);
    expect(find.textContaining('Chưa tìm được vị trí'), findsOneWidget);
  });

  testWidgets('Màn nhỏ cuộn được và điều hướng từ chi tiết đúng đơn', (
    tester,
  ) async {
    ApiService.token = 'test';
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => http.Response(
        jsonEncode({'id': 27, 'tien_cod': 245000, 'trang_thai': 'DANG_GIAO'}),
        200,
      ),
    );
    addTearDown(() {
      ApiService.taoClientKiemThu = null;
      ApiService.token = null;
    });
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
