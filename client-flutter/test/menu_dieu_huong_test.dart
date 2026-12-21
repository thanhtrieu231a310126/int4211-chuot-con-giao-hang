import 'dart:convert';

import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/screens/cod_screen.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    ApiService.token = 'test';
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      final data = req.url.path.endsWith('/cod')
          ? {
              'ngay': '2026-12-02',
              'tongCod': 0,
              'soDon': 0,
              'daDoiSoat': false,
              'phieu': null,
              'don': [],
              'lichSuDoiSoat': [],
            }
          : req.url.path.endsWith('/don')
          ? []
          : {'nhan_don': true};
      return http.Response(jsonEncode(data), 200);
    });
  });
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });
  testWidgets('Drawer mo COD, quay lai don, huy va xac nhan dang xuat', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const DsDonScreen(),
        routes: {'/dang-nhap': (_) => const DangNhapScreen()},
      ),
    );
    await tester.pumpAndSettle();
    Future<void> moMenu() async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
    }

    await moMenu();
    await tester.tap(find.text('Danh sách đơn'));
    await tester.pumpAndSettle();
    expect(find.byType(DsDonScreen), findsOneWidget);
    await moMenu();
    await tester.tap(find.text('Tiền thu hộ (COD)'));
    await tester.pumpAndSettle();
    expect(find.byType(CodScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await moMenu();
    await tester.tap(find.text('Đăng xuất tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(ApiService.token, 'test');
    await moMenu();
    await tester.tap(find.text('Đăng xuất tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.byType(DangNhapScreen), findsOneWidget);
    expect(ApiService.token, isNull);
  });
}
