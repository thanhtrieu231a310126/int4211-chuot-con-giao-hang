import 'package:app_client/models/cod.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'cod_test.dart' show duLieu, jsonTra, appTest;

Map<String, dynamic> tonMau({int soNgay = 3}) => {
  'tongDangGiu': soNgay * 100000.25,
  'soNgay': soNgay,
  'theoNgay': List.generate(
    soNgay,
    (i) => {
      'ngay': '2026-11-${(28 - i).toString().padLeft(2, '0')}',
      'tong_cod': '200000.25',
      'so_don': 2,
      'phieu_id': i == 0 ? null : i,
      'trang_thai_phieu': i == 0 ? null : 'CO_CHENH_LECH',
      'da_nop': i == 0 ? null : '100000.00',
      'con_giu': '100000.25',
    },
  ),
};

void main() {
  setUp(() => ApiService.token = 'token-cod');
  tearDown(() async {
    await ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });

  test('GET tổng toàn kỳ đúng Bearer, không ngày hoặc shipperId', () async {
    ApiService.taoClientKiemThu = () => MockClient((r) async {
      expect(r.method, 'GET');
      expect(r.url.path, '/shipper/toi/cod/dang-giu');
      expect(r.url.queryParameters, isEmpty);
      expect(r.headers['Authorization'], 'Bearer token-cod');
      return jsonTra(tonMau(soNgay: 20));
    });
    final ton = await ApiService.layCodDangGiu();
    expect(ton.soNgay, 20);
    expect(ton.theoNgay.length, 20);
    expect(ton.tongDangGiu, 2000005);
    expect(ton.theoNgay.first.conGiu, 100000.25);
  });

  test('Không đoán số dư từ ngày hay phiếu: giữ nguyên số backend trả', () {
    final ton = CodDangGiu.fromJson({...tonMau(), 'tongDangGiu': 999999.75});
    expect(ton.tongDangGiu, 999999.75);
    expect(ton.theoNgay.first.conGiu, 100000.25);
  });

  test('Dữ liệu tổng sai không bị đổi thành số 0', () async {
    for (final value in [
      {...tonMau(), 'tongDangGiu': -1},
      {...tonMau(), 'tongDangGiu': 'NaN'},
      {...tonMau(), 'tongDangGiu': 1.001},
      {...tonMau(), 'soNgay': 4},
      {...tonMau(), 'theoNgay': []},
      {'tongDangGiu': 1, 'soNgay': 0, 'theoNgay': []},
      {
        'tongDangGiu': 0,
        'soNgay': 1,
        'theoNgay': [tonMau()['theoNgay'][0]],
      },
    ]) {
      ApiService.taoClientKiemThu = () =>
          MockClient((_) async => jsonTra(value));
      await expectLater(ApiService.layCodDangGiu(), throwsException);
    }
    expect(
      CodDangGiu.fromJson({'tongDangGiu': 0, 'soNgay': 0, 'theoNgay': []})
          .tongDangGiu,
      0,
    );
  });

  testWidgets('Tổng nhiều ngày không đổi khi chọn ngày; hiển thị từng ngày', (
    tester,
  ) async {
    final dailyQueries = <Map<String, String>>[];
    ApiService.taoClientKiemThu = () => MockClient((r) async {
      if (r.url.path.endsWith('/dang-giu')) {
        expect(r.url.queryParameters, isEmpty);
        return jsonTra(tonMau());
      }
      dailyQueries.add(r.url.queryParameters);
      return jsonTra(
        duLieu(ngay: r.url.queryParameters['ngay'] ?? '2026-12-02', rong: true),
      );
    });
    await tester.pumpWidget(appTest());
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('tong-cod-con-giu'))).data,
      '300.000,75 đ',
    );
    expect(find.text('28/11/2026'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byIcon(Icons.calendar_today_outlined),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem'));
    await tester.pumpAndSettle();
    expect(dailyQueries.last.containsKey('ngay'), true);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('tong-cod-con-giu')),
      -350,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('tong-cod-con-giu'))).data,
      '300.000,75 đ',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Lỗi tổng không hiện tiền ngày thay số tồn; thử lại lấy tổng mới',
    (tester) async {
      var calls = 0;
      ApiService.taoClientKiemThu = () => MockClient((r) async {
        if (r.url.path.endsWith('/dang-giu')) {
          calls++;
          return calls == 1
              ? jsonTra({'loi': 'Lỗi tổng còn giữ'}, 503)
              : jsonTra(tonMau());
        }
        return jsonTra(duLieu());
      });
      await tester.pumpWidget(appTest());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tong-cod-con-giu')), findsNothing);
      expect(find.text('Thử lại'), findsOneWidget);
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('tong-cod-con-giu')))
            .data,
        '300.000,75 đ',
      );
      expect(calls, 2);
    },
  );
}
