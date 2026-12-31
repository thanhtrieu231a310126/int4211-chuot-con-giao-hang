import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/models/lich_su_giao.dart';
import 'package:app_client/screens/lich_su_giao_screen.dart';
import 'package:app_client/screens/chi_tiet_don_screen.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/widgets/anh_bang_chung.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const don = DonHang(
  id: 15,
  maDon: 'TEST15',
  tenNguoiNhan: 'Người nhận',
  diaChi: 'Địa chỉ',
  trangThai: 'DANG_GIAO',
  tienCod: 1000,
);
Map<String, dynamic> moc({String? url}) => {
  'trang_thai': 'THAT_BAI',
  'thoi_diem': '2026-12-01T18:30:00Z',
  'ten_nguoi_cap_nhat': 'Người giao',
  'ghi_chu': 'Hẹn lại',
  'ly_do': 'Không liên lạc được',
  'anh_url': url,
};

class AnhClient extends Fake implements HttpClient {
  final Stream<List<int>> chunks;
  AnhClient(this.chunks);
  @override
  Future<HttpClientRequest> getUrl(Uri uri) async => AnhRequest(chunks);
}

class AnhRequest extends Fake implements HttpClientRequest {
  final Stream<List<int>> chunks;
  AnhRequest(this.chunks);
  @override
  Future<HttpClientResponse> close() async => AnhResponse(chunks);
}

class AnhResponse extends StreamView<List<int>> implements HttpClientResponse {
  AnhResponse(super.stream);
  @override
  int get statusCode => 200;
  @override
  int get contentLength => -1;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    ApiService.token = 'test';
  });
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });
  test('GET dung don va Bearer, parse moc va gio VN', () async {
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      expect(req.method, 'GET');
      expect(req.url.path, '/don-giao/15');
      expect(req.headers['Authorization'], 'Bearer test');
      return http.Response(
        jsonEncode({
          'id': 15,
          'lichSu': [moc()],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final ds = await ApiService.layLichSuGiao(15);
    expect(ds.single.tenTrangThai, 'Giao thất bại');
    expect(ds.single.gioVietNam, '02/12/2026 01:30 (giờ Việt Nam)');
    expect(ds.single.anhUrl, '');
  });
  test('Khong chap nhan sai don hoac JSON lich su hong', () async {
    for (final data in [
      {'id': 16, 'lichSu': []},
      {
        'id': 15,
        'lichSu': [{}],
      },
    ]) {
      ApiService.taoClientKiemThu = () =>
          MockClient((_) async => http.Response(jsonEncode(data), 200));
      await expectLater(ApiService.layLichSuGiao(15), throwsException);
    }
    expect(
      () => MocGiaoHang.fromJson({...moc(), 'thoi_diem': 'sai'}),
      throwsFormatException,
    );
  });
  testWidgets('Tu chi tiet mo lich su, hien ly do va quay lai', (tester) async {
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => http.Response(
        jsonEncode({
          'id': 15,
          'lichSu': [moc()],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: ChiTietDonScreen(don: don, tenTrangThai: 'Đang giao'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Xem lịch sử giao hàng'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Xem lịch sử giao hàng'));
    await tester.pumpAndSettle();
    expect(find.byType(LichSuGiaoScreen), findsOneWidget);
    expect(find.text('Lý do: Không liên lạc được'), findsOneWidget);
    expect(find.text('Hẹn lại'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ChiTietDonScreen), findsOneWidget);
  });
  testWidgets('Loi API cho thu lai va hien lich su rong', (tester) async {
    var calls = 0;
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => ++calls == 1
          ? http.Response('{}', 503)
          : http.Response('{"id":15,"lichSu":[]}', 200),
    );
    await tester.pumpWidget(
      const MaterialApp(home: LichSuGiaoScreen(don: don)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Đơn chưa có lịch sử giao hàng.'), findsOneWidget);
    expect(calls, 2);
  });
  testWidgets('401 xoa token va ve login', (tester) async {
    ApiService.taoClientKiemThu = () =>
        MockClient((_) async => http.Response('{}', 401));
    await tester.pumpWidget(
      MaterialApp(
        home: const LichSuGiaoScreen(don: don),
        routes: {'/dang-nhap': (_) => const DangNhapScreen()},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DangNhapScreen), findsOneWidget);
    expect(ApiService.token, isNull);
  });
  testWidgets('URL anh sai duoc bao, anh mang loi khong vang man', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AnhBangChung(url: 'file:///bad')),
      ),
    );
    expect(
      find.text('Đường dẫn ảnh chưa hợp lệ. Bạn hãy tải lại lịch sử.'),
      findsOneWidget,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnhBangChung(url: 'https://example.invalid/test.png'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Chưa tải được ảnh. Bạn hãy kiểm tra kết nối rồi tải lại lịch sử.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('Anh URL hien tien do khi tai, hien anh khi nhan du du lieu', (
    tester,
  ) async {
    final stream = StreamController<List<int>>();
    debugNetworkImageHttpClientProvider = () => AnhClient(stream.stream);
    addTearDown(() {
      debugNetworkImageHttpClientProvider = null;
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnhBangChung(url: 'https://example.invalid/success.png'),
        ),
      ),
    );
    await tester.pump();
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    stream.add(bytes.sublist(0, 20));
    await tester.pump();
    await tester.pump();
    expect(find.text('Đang tải ảnh bằng chứng…'), findsOneWidget);
    stream.add(bytes.sublist(20));
    await stream.close();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Đang tải ảnh bằng chứng…'), findsNothing);
    expect(find.byType(RawImage), findsOneWidget);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(tester.takeException(), isNull);
    debugNetworkImageHttpClientProvider = null;
  });
}
