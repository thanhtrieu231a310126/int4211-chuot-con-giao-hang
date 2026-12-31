import 'dart:convert';

import 'package:flutter/material.dart';

import 'ket_qua_giao_test.dart' show appTest, bam, gui, jsonTra;

import 'package:app_client/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });
  test(
    'Danh muc seed hien co dau nhung giu nguyen ID ma va mo ta goc',
    () async {
      final cases = [
        [
          'KHONG_LIEN_LAC',
          'Khong lien lac duoc voi nguoi nhan sau 3 lan goi',
          'Không liên lạc được với người nhận sau 3 lần gọi',
        ],
        [
          'KHACH_TU_CHOI',
          'Khach hang tu choi nhan hang',
          'Khách hàng từ chối nhận hàng',
        ],
        [
          'SAI_DIA_CHI',
          'Dia chi giao hang khong chinh xac hoac khong tim thay',
          'Địa chỉ giao hàng không chính xác hoặc không tìm thấy',
        ],
        [
          'HEN_LAI_NGAY',
          'Khach hen giao lai vao khung gio khac',
          'Khách hẹn giao lại vào khung giờ khác',
        ],
        [
          'HU_HONG_HANG',
          'Hang hoa bi hu hong trong qua trinh van chuyen',
          'Hàng hóa bị hư hỏng trong quá trình vận chuyển',
        ],
      ];
      ApiService.token = 'test';
      ApiService.taoClientKiemThu = () => MockClient(
        (_) async => http.Response(
          jsonEncode(
            List.generate(
              cases.length,
              (i) => {'id': 101 + i, 'ma': cases[i][0], 'mo_ta': cases[i][1]},
            ),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      final ds = await ApiService.layLyDoThatBai();
      for (var i = 0; i < ds.length; i++) {
        expect(ds[i].id, 101 + i);
        expect(ds[i].ma, cases[i][0]);
        expect(ds[i].moTa, cases[i][1]);
        expect(ds[i].moTaHienThi, cases[i][2]);
      }
    },
  );
  test('Khong ghi de mo ta moi hoac ly do khong biet', () {
    for (final raw in ['Khách hẹn giao lại vào ngày mai', 'Lý do mới']) {
      expect(LyDoThatBai(9, raw, ma: 'HEN_LAI_NGAY').moTaHienThi, raw);
      expect(LyDoThatBai(9, raw, ma: 'MA_MOI').moTaHienThi, raw);
    }
  });
  testWidgets('Chon ly do co dau van gui dung ID, dong dai khong tran', (
    tester,
  ) async {
    ApiService.token = 'test';
    int? lyDoGui;
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      if (req.url.path == '/ly-do-that-bai') {
        return jsonTra([
          {
            'id': 103,
            'ma': 'SAI_DIA_CHI',
            'mo_ta': 'Dia chi giao hang khong chinh xac hoac khong tim thay',
          },
        ]);
      }
      if (req.method == 'POST') {
        return jsonTra({'anhUrl': 'https://storage.test/test.png'});
      }
      if (req.method == 'PATCH') {
        lyDoGui = jsonDecode(req.body)['lyDoId'] as int;
        return jsonTra({'loi': 'Lỗi kiểm thử'}, 503);
      }
      return jsonTra({});
    });
    await tester.pumpWidget(appTest(thanhCong: false));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Địa chỉ giao hàng không chính xác hoặc không tìm thấy').last,
    );
    await tester.pumpAndSettle();
    await bam(tester, 'Chụp ảnh bằng chứng');
    await tester.scrollUntilVisible(
      find.text('Xác nhận giao thất bại'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await gui(tester, thanhCong: false);
    expect(lyDoGui, 103);
    expect(tester.takeException(), isNull);
  });
}
