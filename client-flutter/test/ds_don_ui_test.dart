import 'dart:convert';

import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    ApiService.token = 'test';
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      expect(req.method, 'GET');
      final data = req.url.path.endsWith('/don')
          ? List.generate(
              20,
              (i) => {
                'id': i + 1,
                'ma_van_don': 'UI${i + 1}',
                'nguoi_nhan': 'Người nhận có tên dài để kiểm tra xuống dòng',
                'dia_chi': '123 Đường Nguyễn Thị Minh Khai, Phường Bến Thành, Thành phố Hồ Chí Minh',
                'trang_thai': i == 0 ? 'DA_GAN' : 'DANG_GIAO',
                'tien_cod': 12345678,
                'trong_luong': 1.5,
                if (i != 0)
                  'han_giao': i == 1
                      ? '2000-01-01T00:00:00Z'
                      : '2099-01-01T00:00:00Z',
              },
            )
          : {'nhan_don': true};
      return http.Response(
        jsonEncode(data),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
  });
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });

  testWidgets('20 đơn, địa chỉ dài và chữ lớn không tràn; lọc giữ đúng đơn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const DsDonScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Đã gán (1)'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Đã gán (1)'));
    await tester.pumpAndSettle();
    expect(find.text('UI1'), findsOneWidget);
    expect(find.textContaining('Hạn giao ·'), findsNothing);
    expect(find.textContaining('Quá hạn ·'), findsNothing);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Tất cả (20)'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tất cả (20)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('UI20'),
      350,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
      maxScrolls: 80,
    );
    expect(find.text('UI20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
