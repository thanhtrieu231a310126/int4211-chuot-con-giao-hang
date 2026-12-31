import 'dart:async';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/screens/ket_qua_giao_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'ket_qua_giao_test.dart' show donTest, bam, gui, jsonTra, anhPng;

import 'package:image_picker/image_picker.dart';

void main() {
  setUp(() => ApiService.token = 'test');
  tearDown(() {
    ApiService.token = null;
    ApiService.taoClientKiemThu = null;
  });
  testWidgets('Có ghi chú: chặn thoát, ở lại hoặc lưu rồi thoát', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const KetQuaGiaoScreen(don: donTest, thanhCong: true),
                ),
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await bam(tester, 'Mở');
    await tester.enterText(find.byType(TextField), 'Ghi chú chưa gửi');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rời màn hình đang soạn?'), findsOneWidget);
    await bam(tester, 'Ở lại');
    expect(find.text('Ghi chú chưa gửi'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await bam(tester, 'Lưu và thoát');
    expect(find.text('Mở'), findsOneWidget);
  });
  testWidgets(
    'Timeout sau ghi thành công: kiểm tra trả về đơn, không PATCH lần hai',
    (tester) async {
      var patches = 0;
      DonHang? result;
      ApiService.taoClientKiemThu = () => MockClient((r) async {
        if (r.method == 'POST') {
          return jsonTra({'anhUrl': 'https://storage.test/a.png'});
        }
        if (r.method == 'PATCH') {
          patches++;
          throw TimeoutException('test');
        }
        return jsonTra({
          'id': 15,
          'tien_cod': 100000,
          'trang_thai': 'THANH_CONG',
        });
      });
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<DonHang>(
                    MaterialPageRoute(
                      builder: (_) => KetQuaGiaoScreen(
                        don: donTest,
                        thanhCong: true,
                        chupAnh: () async =>
                            XFile.fromData(anhPng, name: 'test.png'),
                      ),
                    ),
                  );
                },
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );
      await bam(tester, 'Mở');
      await bam(tester, 'Chụp ảnh bằng chứng');
      await gui(tester);
      expect(find.text('Kiểm tra kết quả trên máy chủ'), findsOneWidget);
      await bam(tester, 'Kiểm tra kết quả trên máy chủ');
      expect(patches, 1);
      expect(result!.trangThai, 'THANH_CONG');
    },
  );
}
