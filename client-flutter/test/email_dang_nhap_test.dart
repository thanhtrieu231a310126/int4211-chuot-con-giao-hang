import 'dart:convert';

import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });
  testWidgets('Email rong, khoang trang va sai dinh dang bi chan truoc API', (
    tester,
  ) async {
    var calls = 0;
    ApiService.taoClientKiemThu = () => MockClient((_) async {
      calls++;
      return http.Response('{}', 500);
    });
    await tester.pumpWidget(const MaterialApp(home: DangNhapScreen()));
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    for (final email in [
      '',
      '   ',
      'khong-co-at',
      'a@@b.vn',
      'a@b',
      'a b@c.vn',
      '${'a' * 250}@test.vn',
    ]) {
      await tester.enterText(find.byType(TextFormField).first, email);
      await tester.tap(find.text('ĐĂNG NHẬP'));
      await tester.pumpAndSettle();
      expect(find.byType(DangNhapScreen), findsOneWidget);
      expect(calls, 0);
    }
  });
  testWidgets('Email hop le duoc trim, mat khau giu nguyen, vao danh sach', (
    tester,
  ) async {
    var calls = 0;
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      if (req.method == 'POST') {
        calls++;
        final body = jsonDecode(req.body);
        expect(body['email'], 'shipper@test.vn');
        expect(body['matKhau'], ' secret ');
        return http.Response(
          '{"token":"test","nguoiDung":{"vaiTro":"SHIPPER"}}',
          200,
        );
      }
      return http.Response(
        req.url.path.endsWith('/don') ? '[]' : '{"nhan_don":true}',
        200,
      );
    });
    await tester.pumpWidget(const MaterialApp(home: DangNhapScreen()));
    await tester.enterText(
      find.byType(TextFormField).first,
      '  shipper@test.vn  ',
    );
    await tester.enterText(find.byType(TextFormField).at(1), ' secret ');
    await tester.tap(find.text('ĐĂNG NHẬP'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.byType(DsDonScreen), findsOneWidget);
  });
}
