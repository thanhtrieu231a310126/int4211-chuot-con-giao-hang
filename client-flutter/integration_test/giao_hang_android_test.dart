import 'dart:convert';

import 'package:app_client/main.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';

// Camera Android that, HTTP gia lap: khong doi du lieu Render cua nhom.
// Khi thay E2E_CAMERA_READY, chup va chap nhan anh trong camera may ao.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android camera va toan luong giao hang voi API gia lap', (
    tester,
  ) async {
    var nhanDon = true;
    var uploads = 0;
    final trangThai = {1: 'DA_GAN', 2: 'DA_GAN'};
    final lichSu = <String>[];
    Map<String, Object> don(int id) => {
      'id': id,
      'ma_van_don': 'E2E00$id',
      'nguoi_nhan': 'Nguoi nhan thu $id',
      'sdt_nhan': '0900000000',
      'dia_chi': 'Dia chi kiem thu',
      'phuong_xa': 'Phuong thu',
      'trang_thai': trangThai[id]!,
      'tien_cod': '100000',
      'trong_luong': '1.5',
      'han_giao': '2026-12-04T12:00:00Z',
    };
    http.Response jsonTra(Object data, [int code = 200]) => http.Response(
      jsonEncode(data),
      code,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

    Future<void> bam(String text) async {
      final finder = find.text(text);
      if (finder.evaluate().isEmpty &&
          find.byType(ListView).evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(
          finder,
          150,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      final hetHan = DateTime.now().add(const Duration(seconds: 15));
      while (finder.evaluate().isEmpty && DateTime.now().isBefore(hetHan)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> xacNhanBuoc(String text) async {
      await bam(text);
      await bam('Xác nhận');
    }

    Future<void> chupAnh(int lan) async {
      await bam('Chụp ảnh bằng chứng');
      debugPrint('E2E_CAMERA_READY $lan');
      final hetHan = DateTime.now().add(const Duration(minutes: 2));
      while (find.text('Chụp lại ảnh').evaluate().isEmpty &&
          DateTime.now().isBefore(hetHan)) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
      expect(find.text('Chụp lại ảnh'), findsOneWidget);
      debugPrint('E2E_CAMERA_CAPTURED $lan');
    }

    ApiService.taoClientKiemThu = () => MockClient((req) async {
      final path = req.url.path;
      debugPrint('E2E_HTTP ${req.method} $path');
      if (path == '/auth/dang-nhap') {
        return jsonTra({
          'token': 'e2e-token',
          'nguoiDung': {'vaiTro': 'SHIPPER'},
        });
      }
      if (req.headers['Authorization'] != 'Bearer e2e-token') {
        throw StateError('Test request missing Bearer token');
      }
      if (path == '/shipper/toi') return jsonTra({'nhan_don': nhanDon});
      if (path == '/shipper/toi/trang-thai') {
        nhanDon = jsonDecode(req.body)['nhanDon'] as bool;
        return jsonTra({'nhan_don': nhanDon});
      }
      if (path == '/shipper/toi/don') {
        return jsonTra([
          for (final id in [1, 2])
            if (!['THANH_CONG', 'THAT_BAI'].contains(trangThai[id])) don(id),
        ]);
      }
      if (path == '/ly-do-that-bai') {
        return jsonTra([
          {'id': 7, 'mo_ta': 'Khong lien lac duoc'},
        ]);
      }
      if (path == '/upload/anh') {
        uploads++;
        if (!(req.headers['content-type'] ?? '').contains(
              'multipart/form-data',
            ) ||
            !latin1.decode(req.bodyBytes).contains('name="anh"') ||
            req.bodyBytes.length <= 1000) {
          throw StateError('Invalid image multipart test request');
        }
        debugPrint('E2E_UPLOAD $uploads bytes=${req.bodyBytes.length}');
        if (uploads == 1) {
          return jsonTra({'loi': 'Kho anh thu nghiem dang ban'}, 503);
        }
        return jsonTra({'anhUrl': 'https://e2e.invalid/anh/$uploads.jpg'});
      }
      final match = RegExp(r'^/don-giao/(\d+)/trang-thai$').firstMatch(path);
      if (match != null) {
        final id = int.parse(match[1]!);
        final body = jsonDecode(req.body) as Map;
        final moi = body['trangThai'] as String;
        if (moi == 'THAT_BAI') {
          if (body['lyDoId'] != 7 || body['ghiChu'] != 'Goi 3 lan') {
            throw StateError('Invalid failure reason or note');
          }
        }
        if (['THANH_CONG', 'THAT_BAI'].contains(moi)) {
          if (!(body['anhUrl'] as String).startsWith(
            'https://e2e.invalid/anh/',
          )) {
            throw StateError('Missing test proof image URL');
          }
        }
        trangThai[id] = moi;
        lichSu.add('$id:$moi');
        return jsonTra(don(id));
      }
      throw StateError('Unexpected test endpoint $path');
    });
    try {
      await tester.pumpWidget(const AppClient());
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'shipper@e2e.invalid',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'test-only');
      await bam('ĐĂNG NHẬP');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      for (
        var i = 0;
        i < 20 && find.text('E2E001 - Nguoi nhan thu 1').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
      }
      debugPrint(
        'E2E_SCREEN ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join('|')}',
      );
      expect(find.text('E2E001 - Nguoi nhan thu 1'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(nhanDon, false);
      expect(find.text('E2E001 - Nguoi nhan thu 1'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(nhanDon, true);

      await bam('E2E001 - Nguoi nhan thu 1');
      await xacNhanBuoc('Đã lấy hàng');
      await xacNhanBuoc('Bắt đầu giao');
      await bam('Giao thành công');
      await chupAnh(1);
      await xacNhanBuoc('Xác nhận giao thành công');
      expect(find.text('Kho anh thu nghiem dang ban'), findsOneWidget);
      expect(trangThai[1], 'DANG_GIAO');
      await xacNhanBuoc('Xác nhận giao thành công');
      expect(find.text('Giao thành công'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('E2E001 - Nguoi nhan thu 1'), findsNothing);

      await bam('E2E002 - Nguoi nhan thu 2');
      await xacNhanBuoc('Đã lấy hàng');
      await xacNhanBuoc('Bắt đầu giao');
      await bam('Giao thất bại');
      await chupAnh(2);
      await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Khong lien lac duoc').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Goi 3 lan');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await xacNhanBuoc('Xác nhận giao thất bại');
      expect(find.text('Giao thất bại'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Chưa có đơn nào được giao'), findsOneWidget);
      await tester.tap(find.byTooltip('Đăng xuất'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
      await tester.pumpAndSettle();
      expect(ApiService.token, isNull);
      expect(find.text('ĐĂNG NHẬP'), findsOneWidget);
      expect(uploads, 3);
      expect(lichSu, [
        '1:DA_LAY_HANG',
        '1:DANG_GIAO',
        '1:THANH_CONG',
        '2:DA_LAY_HANG',
        '2:DANG_GIAO',
        '2:THAT_BAI',
      ]);
      debugPrint('E2E_PASSED camera=2 uploads=3 steps=${lichSu.join(',')}');
    } finally {
      ApiService.taoClientKiemThu = null;
      await ApiService.dangXuat();
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
