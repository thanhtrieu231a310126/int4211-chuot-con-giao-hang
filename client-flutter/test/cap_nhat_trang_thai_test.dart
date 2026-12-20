import 'dart:async';
import 'dart:convert';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/screens/chi_tiet_don_screen.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> duLieuDon(String trangThai) => {
  'id': 15,
  'ma_van_don': 'TEST015',
  'nguoi_nhan': 'Người nhận kiểm thử',
  'dia_chi': 'Địa chỉ kiểm thử',
  'trang_thai': trangThai,
  'tien_cod': '100000',
  'trong_luong': '1.5',
};

http.Response traDon(String trangThai) => http.Response(
  jsonEncode(duLieuDon(trangThai)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Widget appChiTiet({String trangThai = 'DA_GAN'}) => MaterialApp(
  home: ChiTietDonScreen(
    don: DonHang.fromJson(duLieuDon(trangThai)),
    tenTrangThai: 'Đã gán',
  ),
  routes: {'/dang-nhap': (_) => const DangNhapScreen()},
);

Future<void> bamXacNhan(WidgetTester tester, String nut) async {
  await tester.tap(find.widgetWithText(FilledButton, nut));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Xác nhận'));
  await tester.pump();
}

void main() {
  setUp(() => ApiService.token = 'token-test');
  tearDown(ApiService.dangXuat);

  testWidgets('Huy xac nhan khong goi PATCH', (tester) async {
    var soLan = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appChiTiet());
        await tester.tap(find.widgetWithText(FilledButton, 'Đã lấy hàng'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hủy'));
        await tester.pumpAndSettle();
        expect(soLan, 0);
        expect(
          find.widgetWithText(FilledButton, 'Đã lấy hàng'),
          findsOneWidget,
        );
      },
      () => MockClient((_) async {
        soLan++;
        return traDon('DA_LAY_HANG');
      }),
    );
  });

  testWidgets('Chi doi sau phan hoi, chan bam trung va di dung hai buoc', (
    tester,
  ) async {
    var soLan = 0;
    final choPhanHoi = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appChiTiet());
        await bamXacNhan(tester, 'Đã lấy hàng');
        await tester.pump(const Duration(milliseconds: 300));
        expect(soLan, 1);
        expect(find.text('Đã gán'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Đang xử lý…'),
              )
              .onPressed,
          isNull,
        );
        choPhanHoi.complete(traDon('DA_LAY_HANG'));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(FilledButton, 'Bắt đầu giao'),
          findsOneWidget,
        );
        await bamXacNhan(tester, 'Bắt đầu giao');
        await tester.pumpAndSettle();
        expect(find.text('Đang giao'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Bắt đầu giao'), findsNothing);
        expect(
          find.widgetWithText(FilledButton, 'Giao thành công'),
          findsOneWidget,
        );
        expect(soLan, 2);
      },
      () => MockClient((request) async {
        soLan++;
        expect(request.method, 'PATCH');
        expect(request.url.path, '/don-giao/15/trang-thai');
        expect(request.headers['Authorization'], 'Bearer token-test');
        expect(jsonDecode(request.body), {
          'trangThai': soLan == 1 ? 'DA_LAY_HANG' : 'DANG_GIAO',
        });
        return soLan == 1 ? choPhanHoi.future : traDon('DANG_GIAO');
      }),
    );
  });

  for (final ma in [403, 409, 500]) {
    testWidgets('Loi $ma giu trang thai va khoa gui neu ket qua chua ro', (
      tester,
    ) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(appChiTiet());
          await bamXacNhan(tester, 'Đã lấy hàng');
          await tester.pumpAndSettle();
          expect(find.text('Đã gán'), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, 'Bắt đầu giao'),
            findsNothing,
          );
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Đã lấy hàng'),
                )
                .onPressed,
            ma == 403 ? isNotNull : isNull,
          );
          expect(find.textContaining('Loi kiem thu'), findsOneWidget);
          if (ma != 403) {
            expect(
              find.textContaining('Kết quả cập nhật chưa rõ'),
              findsOneWidget,
            );
          }
        },
        () => MockClient(
          (_) async => http.Response('{"loi":"Loi kiem thu"}', ma),
        ),
      );
    });
  }

  testWidgets('PATCH 401 xoa phien va ve dang nhap', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(appChiTiet());
      await bamXacNhan(tester, 'Đã lấy hàng');
      await tester.pumpAndSettle();
      expect(ApiService.token, isNull);
      expect(find.byType(DangNhapScreen), findsOneWidget);
      expect(find.byType(ChiTietDonScreen), findsNothing);
    }, () => MockClient((_) async => http.Response('{}', 401)));
  });

  test('Khong nhan phan hoi sai don hoac sai trang thai', () async {
    for (final duLieu in [
      {...duLieuDon('DA_LAY_HANG'), 'id': 99},
      duLieuDon('DA_GAN'),
    ]) {
      await http.runWithClient(() async {
        await expectLater(
          ApiService.capNhatTienTrinh(15, 'DA_LAY_HANG'),
          throwsException,
        );
      }, () => MockClient((_) async => http.Response(jsonEncode(duLieu), 200)));
    }
  });

  testWidgets('Quay lai danh sach tai lai trang thai tu server', (
    tester,
  ) async {
    var trangThai = 'DA_GAN';
    var soLanTai = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: DsDonScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.text('TEST015'));
        await tester.pumpAndSettle();
        await bamXacNhan(tester, 'Đã lấy hàng');
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(soLanTai, 2);
        expect(find.text('Đã lấy hàng'), findsOneWidget);
      },
      () => MockClient((request) async {
        if (request.method == 'PATCH') {
          trangThai = 'DA_LAY_HANG';
          return traDon(trangThai);
        }
        if (request.url.path == '/shipper/toi') {
          return http.Response('{"nhan_don":true}', 200);
        }
        soLanTai++;
        return http.Response(
          jsonEncode([duLieuDon(trangThai)]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
  });
}
