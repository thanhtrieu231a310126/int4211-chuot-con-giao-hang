import 'package:flutter/material.dart';
import 'package:app_client/screens/lich_su_giao_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:http/testing.dart';

import 'cod_test.dart' show jsonTra;
import 'lich_su_giao_test.dart' show don;

import 'package:app_client/models/ly_do_hien_thi.dart';
import 'package:app_client/models/lich_su_giao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Toàn bộ lý do mẫu cũ có dấu ở danh mục và lịch sử', () {
    for (final entry in LyDoHienThi.seed.entries) {
      expect(LyDoHienThi.moTa(entry.value.$1), entry.value.$2);
      expect(LyDoHienThi.moTa(entry.value.$1, ma: entry.key), entry.value.$2);
      expect(
        LyDoHienThi.ghiChu('[${entry.key}] ${entry.value.$1}'),
        entry.value.$2,
      );
      expect(
        LyDoHienThi.ghiChu('[${entry.key}] ${entry.value.$1}\nkhach hen 3h'),
        '${entry.value.$2}\nkhach hen 3h',
      );
    }
  });
  test('Giữ nguyên dữ liệu mới, ghi chú tự do, mã lạ và không khớp', () {
    for (final raw in [
      'khach hen 3h',
      'Địa chỉ không chính xác',
      '[SAI_DIA_CHI] dia chi moi',
      '[MA_MOI] Noi dung moi',
    ]) {
      expect(LyDoHienThi.moTa(raw), raw);
      expect(LyDoHienThi.ghiChu(raw), raw);
    }
    expect(
      LyDoHienThi.moTa('Khach hang tu choi nhan hang', ma: 'MA_MOI'),
      'Khach hang tu choi nhan hang',
    );
  });
  test('Mốc lịch sử giữ raw nhưng hiển thị lý do và ghi chú có dấu', () {
    const raw = 'Dia chi giao hang khong chinh xac hoac khong tim thay';
    final moc = MocGiaoHang.fromJson({
      'trang_thai': 'THAT_BAI',
      'thoi_diem': '2026-12-22T06:10:00Z',
      'ly_do': raw,
      'ghi_chu': '[SAI_DIA_CHI] $raw',
      'anh_url': 'https://example.com/a.jpg',
    });
    expect(moc.lyDo, raw);
    expect(moc.ghiChu, '[SAI_DIA_CHI] $raw');
    expect(
      moc.lyDoHienThi,
      'Địa chỉ giao hàng không chính xác hoặc không tìm thấy',
    );
    expect(moc.ghiChuHienThi, moc.lyDoHienThi);
  });
  testWidgets('Lịch sử hiển thị có dấu cho lý do và ghi chú backend cũ', (
    tester,
  ) async {
    const raw = 'Dia chi giao hang khong chinh xac hoac khong tim thay';
    const vi = 'Địa chỉ giao hàng không chính xác hoặc không tìm thấy';
    ApiService.token = 'test';
    ApiService.taoClientKiemThu = () => MockClient(
      (_) async => jsonTra({
        'id': 15,
        'lichSu': [
          {
            'trang_thai': 'THAT_BAI',
            'thoi_diem': '2026-12-22T06:10:00Z',
            'ly_do': raw,
            'ghi_chu': '[SAI_DIA_CHI] $raw',
          },
        ],
      }),
    );
    addTearDown(() {
      ApiService.token = null;
      ApiService.taoClientKiemThu = null;
    });
    await tester.pumpWidget(
      const MaterialApp(home: LichSuGiaoScreen(don: don)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lý do: $vi'), findsOneWidget);
    expect(find.text(vi), findsOneWidget);
    expect(find.textContaining('[SAI_DIA_CHI]'), findsNothing);
    expect(find.textContaining(raw), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
