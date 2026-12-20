import 'dart:convert';

import 'package:app_client/services/api_service.dart';
import 'package:app_client/screens/khoi_dong_screen.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ds_don_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.token = null;
  });
  tearDown(() {
    ApiService.taoClientKiemThu = null;
  });
  test(
    'Dang nhap luu token, mo lai xac nhan bang GET khong dang nhap lai',
    () async {
      var login = 0;
      ApiService.taoClientKiemThu = () => MockClient((req) async {
        if (req.method == 'POST') {
          login++;
          return http.Response(
            jsonEncode({
              'token': 'saved-token',
              'nguoiDung': {'vaiTro': 'SHIPPER'},
            }),
            200,
          );
        }
        expect(req.headers['Authorization'], 'Bearer saved-token');
        return http.Response('{"nhan_don":true}', 200);
      });
      await ApiService.dangNhap('a@b.vn', 'test');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ApiService.khoaToken), 'saved-token');
      ApiService.token = null;
      expect(await ApiService.khoiPhucPhien(), isTrue);
      expect(login, 1);
      await ApiService.dangXuat();
      expect(prefs.containsKey(ApiService.khoaToken), isFalse);
      expect(await ApiService.khoiPhucPhien(), isFalse);
    },
  );
  for (final status in [401, 403]) {
    test('Phien $status bi xoa ca RAM va bo nho', () async {
      SharedPreferences.setMockInitialValues({ApiService.khoaToken: 'bad'});
      ApiService.taoClientKiemThu = () =>
          MockClient((_) async => http.Response('{}', status));
      expect(await ApiService.khoiPhucPhien(), isFalse);
      expect(ApiService.token, isNull);
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          ApiService.khoaToken,
        ),
        isFalse,
      );
    });
  }
  test('Loi mang khong xoa phien, thu lai duoc', () async {
    SharedPreferences.setMockInitialValues({ApiService.khoaToken: 'saved'});
    ApiService.taoClientKiemThu = () =>
        MockClient((_) async => throw http.ClientException('offline'));
    await expectLater(ApiService.khoiPhucPhien(), throwsException);
    expect(
      (await SharedPreferences.getInstance()).getString(ApiService.khoaToken),
      'saved',
    );
    ApiService.taoClientKiemThu = () =>
        MockClient((_) async => http.Response('{"nhan_don":false}', 200));
    expect(await ApiService.khoiPhucPhien(), isTrue);
  });
  test('Du lieu luu sai kieu hoac rong duoc don', () async {
    for (final value in [123, '   ']) {
      SharedPreferences.setMockInitialValues({ApiService.khoaToken: value});
      expect(await ApiService.khoiPhucPhien(), isFalse);
    }
  });
  testWidgets('Khoi dong khong phien mo login, co phien mo don', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: KhoiDongScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DangNhapScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({ApiService.khoaToken: 'saved'});
    ApiService.taoClientKiemThu = () => MockClient(
      (req) async => http.Response(
        req.url.path.endsWith('/don') ? '[]' : '{"nhan_don":true}',
        200,
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: KhoiDongScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(DsDonScreen), findsOneWidget);
  });
}
