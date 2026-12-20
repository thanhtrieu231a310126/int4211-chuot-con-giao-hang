import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'ket_qua_giao_test.dart' show appTest, bam, gui, jsonTra;

void main() {
  setUp(() {
    ApiService.token = 'test';
  });
  tearDown(() {
    ApiService.dangXuat();
    ApiService.taoClientKiemThu = null;
  });
  Future<void> xoa(WidgetTester tester) async {
    await bam(tester, 'Xóa ảnh');
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa ảnh'));
    await tester.pumpAndSettle();
  }

  testWidgets('Huy xoa giu anh, xoa chan gui, Hoan tac khoi phuc anh', (
    tester,
  ) async {
    var calls = 0;
    ApiService.taoClientKiemThu = () => MockClient((_) async {
      calls++;
      return http.Response('{}', 500);
    });
    await tester.pumpWidget(appTest());
    await bam(tester, 'Chụp ảnh bằng chứng');
    await bam(tester, 'Xóa ảnh');
    await bam(tester, 'Hủy');
    expect(find.text('Chụp lại ảnh'), findsOneWidget);
    await xoa(tester);
    expect(find.text('Chụp ảnh bằng chứng'), findsOneWidget);
    await bam(tester, 'Xác nhận giao thành công');
    expect(calls, 0);
    await bam(tester, 'Hoàn tác');
    expect(find.text('Chụp lại ảnh'), findsOneWidget);
  });
  testWidgets('Hoan tac giu URL da upload, gui lai khong upload trung', (
    tester,
  ) async {
    var uploads = 0;
    ApiService.taoClientKiemThu = () => MockClient((req) async {
      if (req.method == 'GET') {
        return jsonTra({'id': 15, 'tien_cod': 0, 'trang_thai': 'DANG_GIAO'});
      }
      if (req.method == 'POST') {
        uploads++;
        return jsonTra({'anhUrl': 'https://storage.test/evidence.png'});
      }
      return jsonTra({'loi': 'Thử lại'}, 503);
    });
    await tester.pumpWidget(appTest());
    await bam(tester, 'Chụp ảnh bằng chứng');
    await gui(tester);
    expect(uploads, 1);
    await xoa(tester);
    await bam(tester, 'Hoàn tác');
    await bam(tester, 'Kiểm tra kết quả trên máy chủ');
    await gui(tester);
    expect(uploads, 1);
  });
  testWidgets('Chup anh moi sau xoa dong Hoan tac cu', (tester) async {
    await tester.pumpWidget(appTest());
    await bam(tester, 'Chụp ảnh bằng chứng');
    await xoa(tester);
    await bam(tester, 'Chụp ảnh bằng chứng');
    expect(find.text('Hoàn tác'), findsNothing);
    expect(find.text('Chụp lại ảnh'), findsOneWidget);
  });
}
