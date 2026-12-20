import 'dart:async';
import 'dart:convert';

import 'package:app_client/models/cod.dart';
import 'package:app_client/screens/cod_screen.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> duLieu({String ngay = '2026-12-02', bool rong = false}) =>
    {
      'ngay': ngay,
      'tongCod': rong ? 0 : 150000.25,
      'soDon': rong ? 0 : 1,
      'daDoiSoat': false,
      'phieu': null,
      'don': rong
          ? []
          : [
              {
                'ma_van_don': 'COD001',
                'nguoi_nhan': 'Người nhận thử',
                'phuong_xa': 'Phường thử',
                'tien_cod': '150000.25',
                'luc_giao': '2026-12-01T18:30:00Z',
              },
            ],
      'lichSuDoiSoat': [
        {
          'ngay': '2026-12-01',
          'tong_cod': '200000.00',
          'da_nop': '180000.00',
          'chenh_lech': '-20000.00',
          'trang_thai': 'CO_CHENH_LECH',
        },
      ],
    };

http.Response jsonTra(Object value, [int code = 200]) => http.Response(
  jsonEncode(value),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Widget appTest() => MaterialApp(
  home: const CodScreen(),
  routes: {'/dang-nhap': (_) => const DangNhapScreen()},
);

Future<void> cuon(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => ApiService.token = 'token-cod');
  tearDown(() async {
    await ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });

  test('Tien chuoi/so giu phan le va chenh lech am, gio VN qua ngay', () {
    final data = TongQuanCod.fromJson(duLieu());
    expect(tienCod(data.tong), '150.000,25 đ');
    expect(tienCod(data.lichSu.first.chenhLech), '-20.000 đ');
    expect(data.don.first.gioGiao, '01:30 (giờ Việt Nam)');
    expect(data.lichSu.first.tenTrangThai, 'Có chênh lệch');
    expect(
      () => TongQuanCod.fromJson({...duLieu(), 'tongCod': 'sai'}),
      throwsFormatException,
    );
    expect(
      () => TongQuanCod.fromJson({...duLieu(), 'ngay': '2026-02-30'}),
      throwsFormatException,
    );
  });

  test(
    'COD con giu tru so da nop xac nhan, khong tru phieu cho hoac khac ngay',
    () {
      Map<String, dynamic> phieu(
        num nop,
        String state, {
        String ngay = '2026-12-02',
      }) => {
        'ngay': ngay,
        'tong_cod': 150000.25,
        'da_nop': nop,
        'chenh_lech': nop - 150000.25,
        'trang_thai': state,
      };
      TongQuanCod doc(
        num nop,
        String state, {
        bool chot = true,
        String ngay = '2026-12-02',
      }) => TongQuanCod.fromJson({
        ...duLieu(),
        'daDoiSoat': chot,
        'phieu': phieu(nop, state, ngay: ngay),
      });
      expect(TongQuanCod.fromJson(duLieu()).dangGiu, 150000.25);
      expect(doc(150000.25, 'DA_KHOP').dangGiu, 0);
      expect(doc(100000, 'CO_CHENH_LECH').dangGiu, 50000.25);
      expect(doc(160000, 'CO_CHENH_LECH').dangGiu, 0);
      expect(doc(160000, 'CO_CHENH_LECH').nopDu, 9999.75);
      expect(doc(100000, 'CHO_DOI_SOAT', chot: false).dangGiu, 150000.25);
      expect(doc(100000, 'DA_KHOP', ngay: '2026-12-01').dangGiu, 150000.25);
    },
  );

  test('GET dung duong dan/query/Bearer, khong gui shipperId', () async {
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      expect(req.method, 'GET');
      expect(req.url.path, '/shipper/toi/cod');
      expect(req.url.queryParameters, {'ngay': '2026-12-02'});
      expect(req.headers['Authorization'], 'Bearer token-cod');
      return jsonTra(duLieu());
    });
    expect((await ApiService.layCod(ngay: '2026-12-02')).soDon, 1);
  });

  testWidgets('Phieu da chot hien tien da nop va chenh lech', (tester) async {
    final phieu = {
      'ngay': '2026-12-02',
      'tong_cod': '150000.25',
      'da_nop': '150000.25',
      'chenh_lech': '0.00',
      'trang_thai': 'DA_KHOP',
    };
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => jsonTra({...duLieu(), 'daDoiSoat': true, 'phieu': phieu}),
    );
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    expect(find.text('Đã chốt đối soát'), findsOneWidget);
    await cuon(tester, 'Đã nộp');
    expect(find.text('150.000,25 đ'), findsWidgets);
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Chênh lệch').first,
              matching: find.byType(Row),
            )
            .first,
        matching: find.text('0 đ'),
      ),
      findsOneWidget,
    );
  });

  test('JSON sai hoac ngay tra ve khac khong duoc hien nhu 0 dong', () async {
    for (final value in [
      {...duLieu(), 'tongCod': null},
      {...duLieu(), 'ngay': '2026-12-03'},
    ]) {
      ApiService.taoClientKiemThu = () =>
          MockClient((_) async => jsonTra(value));
      await expectLater(ApiService.layCod(ngay: '2026-12-02'), throwsException);
    }
  });

  testWidgets(
    'Cho du lieu, hien tong va don, lich su chenh lech tren man nho',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cho = Completer<http.Response>();
      ApiService.taoClientKiemThu = () => MockClient((_) => cho.future);
      await tester.pumpWidget(appTest());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      cho.complete(jsonTra(duLieu()));
      await tester.pumpAndSettle();
      expect(find.text('150.000,25 đ'), findsWidgets);
      expect(find.text('Đã thu'), findsOneWidget);
      await cuon(tester, 'COD001');
      expect(find.text('Người nhận thử'), findsOneWidget);
      expect(find.text('Tiền thu hộ'), findsOneWidget);
      await cuon(tester, 'Chênh lệch');
      expect(find.text('-20.000 đ'), findsOneWidget);
      expect(find.text('01/12/2026'), findsOneWidget);
      expect(find.text('Có chênh lệch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Ngay rong hien 0 va thong bao ro rang', (tester) async {
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => jsonTra({...duLieu(rong: true), 'lichSuDoiSoat': []}),
    );
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    expect(find.text('0 đ'), findsWidgets);
    await cuon(tester, 'Chưa có đơn giao thành công trong ngày này.');
    await cuon(tester, 'Chưa có lịch sử đối soát.');
  });

  testWidgets('Loi API cho thu lai, khong giu thong ke cu khi tai', (
    tester,
  ) async {
    var lan = 0;
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => ++lan == 1
          ? jsonTra({'loi': 'Lỗi máy chủ thử nghiệm'}, 500)
          : jsonTra(duLieu()),
    );
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    expect(find.text('Lỗi máy chủ thử nghiệm'), findsOneWidget);
    expect(find.text('0 đ'), findsNothing);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('150.000,25 đ'), findsWidgets);
  });

  testWidgets('Chon ngay gui query va Hom nay bo query', (tester) async {
    final queries = <Map<String, String>>[];
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      queries.add(req.url.queryParameters);
      return jsonTra(
        duLieu(
          ngay: req.url.queryParameters['ngay'] ?? '2026-12-17',
          rong: true,
        ),
      );
    });
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem'));
    await tester.pumpAndSettle();
    expect(queries[1].keys, ['ngay']);
    await tester.tap(find.text('Hôm nay'));
    await tester.pumpAndSettle();
    expect(queries.last, isEmpty);
  });

  testWidgets('401 xoa token va stack ve dang nhap', (tester) async {
    ApiService.taoClientKiemThu = () =>
        MockClient((_) async => jsonTra({}, 401));
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    expect(find.byType(DangNhapScreen), findsOneWidget);
    expect(ApiService.token, isNull);
    expect(
      Navigator.of(tester.element(find.byType(DangNhapScreen))).canPop(),
      false,
    );
  });

  testWidgets('Nut COD tren danh sach mo man va quay lai', (tester) async {
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      if (req.url.path.endsWith('/cod')) return jsonTra(duLieu(rong: true));
      if (req.url.path == '/shipper/toi') return jsonTra({'nhan_don': true});
      return jsonTra([]);
    });
    await tester.pumpWidget(const MaterialApp(home: DsDonScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('COD'));
    await tester.pumpAndSettle();
    expect(find.byType(CodScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CodScreen), findsNothing);
    expect(find.text('Đơn của tôi'), findsOneWidget);
  });
}
