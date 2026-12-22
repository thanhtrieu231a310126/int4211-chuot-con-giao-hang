import 'dart:convert';

import 'package:app_client/screens/cod_screen.dart';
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
  testWidgets(
    'COD builder cuon toi duoc phieu cuoi tu API, khong lap hay bo sot',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ApiService.token = 'test';
      ApiService.taoClientKiemThu = () => MockClient(
        (req) async => req.url.path.endsWith('/cod/dang-giu')
            ? http.Response(
                jsonEncode({'tongDangGiu': 0, 'soNgay': 0, 'theoNgay': []}),
                200,
              )
            : http.Response(
                jsonEncode({
                  'ngay': '2026-12-20',
                  'tongCod': 0,
                  'soDon': 0,
                  'daDoiSoat': false,
                  'phieu': null,
                  'don': [],
                  'lichSuDoiSoat': List.generate(
                    14,
                    (i) => {
                      'ngay': '2026-12-${(20 - i).toString().padLeft(2, '0')}',
                      'tong_cod': 1000 + i,
                      'da_nop': 0,
                      'chenh_lech': -1000 - i,
                      'trang_thai': 'CO_CHENH_LECH',
                    },
                  ),
                }),
                200,
              ),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const CodScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final list = tester.widget<ListView>(find.byType(ListView));
      expect(list.childrenDelegate, isA<SliverChildBuilderDelegate>());
      expect(
        tester.getSize(find.byType(Card).first).width,
        tester.getSize(find.byType(ListView)).width - 32,
      );
      expect(find.text('07/12/2026'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('07/12/2026'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('07/12/2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
