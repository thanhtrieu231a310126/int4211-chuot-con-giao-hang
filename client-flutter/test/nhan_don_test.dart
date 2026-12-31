import 'dart:async';
import 'dart:convert';

import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ds_don_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:app_client/widgets/nhan_don_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response traNhanDon(bool value) =>
    http.Response(jsonEncode({'nhan_don': value}), 200);

Widget appPanel({int lanTai = 0}) => MaterialApp(
  home: Scaffold(
    body: NhanDonPanel(lanTai: lanTai, onHetPhien: () {}),
  ),
);

void main() {
  setUp(() => ApiService.token = 'token-test');
  tearDown(ApiService.dangXuat);

  testWidgets('Cho GET moi hien cong tac, khong tu doan trang thai', (
    tester,
  ) async {
    final phanHoi = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appPanel());
        expect(find.byType(SwitchListTile), findsNothing);
        phanHoi.complete(traNhanDon(false));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          false,
        );
        expect(
          find.text('Các đơn đang cầm vẫn giao bình thường.'),
          findsOneWidget,
        );
      },
      () => MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.path, '/shipper/toi');
        expect(req.headers['Authorization'], 'Bearer token-test');
        return phanHoi.future;
      }),
    );
  });

  testWidgets('Cho PATCH xac nhan, khoa bam trung va gui boolean', (
    tester,
  ) async {
    final phanHoi = Completer<http.Response>();
    var patches = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appPanel());
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Switch));
        await tester.pump();
        var tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
        expect(tile.value, true);
        expect(tile.onChanged, isNull);
        expect(patches, 1);
        phanHoi.complete(traNhanDon(false));
        await tester.pumpAndSettle();
        tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
        expect(tile.value, false);
        expect(tile.onChanged, isNotNull);
      },
      () => MockClient((req) async {
        if (req.method == 'GET') return traNhanDon(true);
        patches++;
        expect(req.method, 'PATCH');
        expect(req.url.path, '/shipper/toi/trang-thai');
        expect(req.headers['Authorization'], 'Bearer token-test');
        expect(jsonDecode(req.body), {'nhanDon': false});
        return phanHoi.future;
      }),
    );
  });

  testWidgets('PATCH loi giu gia tri cu, tai lai truoc khi thu tiep', (
    tester,
  ) async {
    var gets = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appPanel());
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          true,
        );
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
          isNull,
        );
        await tester.tap(find.text('Tải lại trạng thái'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          false,
        );
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
          isNotNull,
        );
      },
      () => MockClient((req) async {
        if (req.method == 'GET') return traNhanDon(++gets == 1);
        return http.Response('{"loi":"Loi thu nghiem"}', 500);
      }),
    );
  });

  testWidgets('Ho so loi khong chan danh sach don', (tester) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: DsDonScreen()));
        await tester.pumpAndSettle();
        expect(find.text('TEST001'), findsOneWidget);
        expect(find.byType(SwitchListTile), findsNothing);
        expect(find.text('Tải lại trạng thái'), findsOneWidget);
      },
      () => MockClient((req) async {
        if (req.url.path == '/shipper/toi') return http.Response('{}', 500);
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'ma_van_don': 'TEST001',
              'tien_cod': 0,
              'nguoi_nhan': 'Kiểm thử',
              'trang_thai': 'DA_GAN',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
  });

  testWidgets('GET loi cho tai lai va mo cong tac dung', (tester) async {
    var soLan = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appPanel());
        await tester.pumpAndSettle();
        expect(find.byType(SwitchListTile), findsNothing);
        await tester.tap(find.text('Tải lại trạng thái'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          true,
        );
      },
      () => MockClient(
        (_) async => ++soLan == 1 ? http.Response('{}', 500) : traNhanDon(true),
      ),
    );
  });

  testWidgets('Cap nhat lanTai doc lai trang thai server', (tester) async {
    var gets = 0;
    await http.runWithClient(() async {
      await tester.pumpWidget(appPanel());
      await tester.pumpAndSettle();
      await tester.pumpWidget(appPanel(lanTai: 1));
      await tester.pumpAndSettle();
      expect(gets, 2);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        false,
      );
    }, () => MockClient((_) async => traNhanDon(++gets == 1)));
  });

  test('Khong chap nhan gia tri sai kieu hoac khong khop PATCH', () async {
    await http.runWithClient(
      () async {
        await expectLater(ApiService.layTrangThaiNhanDon(), throwsException);
        await expectLater(
          ApiService.doiTrangThaiNhanDon(true),
          throwsException,
        );
      },
      () => MockClient(
        (req) async => req.method == 'GET'
            ? http.Response('{"nhan_don":"false"}', 200)
            : traNhanDon(false),
      ),
    );
  });

  testWidgets('Ho so 401 dua ve dang nhap', (tester) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: const DsDonScreen(),
            routes: {'/dang-nhap': (_) => const DangNhapScreen()},
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DangNhapScreen), findsOneWidget);
        expect(ApiService.token, isNull);
      },
      () => MockClient(
        (req) async => req.url.path == '/shipper/toi'
            ? http.Response('{}', 401)
            : http.Response('[]', 200),
      ),
    );
  });
}
