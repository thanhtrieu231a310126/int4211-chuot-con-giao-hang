import 'dart:convert';
import 'dart:io';

import 'package:app_client/services/ban_nhap_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ket_qua_giao_test.dart' show anhPng;

void main() {
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('chuotcon-draft-test-');
    BanNhapService.boQuaTrongKiemThu = false;
    BanNhapService.thuMucKiemThu = () async => root;
  });
  tearDown(() async {
    BanNhapService.boQuaTrongKiemThu = true;
    BanNhapService.thuMucKiemThu = null;
    await root.delete(recursive: true);
  });
  test('Lưu ảnh và ghi chú bền vững, tách tài khoản/đơn/kết quả', () async {
    await BanNhapService.luu(
      'userA',
      15,
      true,
      anh: anhPng,
      ghiChu: 'Gọi trước',
      chuaRo: true,
    );
    final x = await BanNhapService.doc('userA', 15, true);
    expect(x!.ghiChu, 'Gọi trước');
    expect(x.anh, anhPng);
    expect(x.chuaRo, true);
    expect(await BanNhapService.doc('userB', 15, true), isNull);
    expect(await BanNhapService.doc('userA', 16, true), isNull);
    expect(await BanNhapService.doc('userA', 15, false), isNull);
    await BanNhapService.xoa('userA', 15, true);
    expect(await BanNhapService.doc('userA', 15, true), isNull);
  });
  test('Ghi tuần tự giữ bản mới, tệp lỗi phục hồi bản trước', () async {
    await Future.wait([
      BanNhapService.luu('A', 1, true, ghiChu: 'cũ'),
      BanNhapService.luu('A', 1, true, ghiChu: 'mới'),
    ]);
    expect((await BanNhapService.doc('A', 1, true))!.ghiChu, 'mới');
    final dir = Directory('${root.path}/ban_nhap_giao/A/1-1');
    final files = await dir.list().cast<File>().toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    await files.first.writeAsString('{broken');
    expect((await BanNhapService.doc('A', 1, true))!.ghiChu, 'cũ');
  });
  test('JWT đổi token cùng chủ vẫn lấy nháp, không ghi token ra tên file', () {
    String token(String id, String nonce) =>
        'x.${base64Url.encode(utf8.encode(jsonEncode({'sub': id, 'nonce': nonce})))}.x';
    expect(
      BanNhapService.chuSoHuu(token('15', 'a')),
      BanNhapService.chuSoHuu(token('15', 'b')),
    );
    expect(
      BanNhapService.chuSoHuu(token('15', 'a')),
      isNot(BanNhapService.chuSoHuu(token('16', 'a'))),
    );
  });
  test('Nháp hết hạn không khôi phục, tệp hỏng báo lỗi', () async {
    await BanNhapService.luu('A', 1, true, ghiChu: 'cũ');
    final dir = Directory('${root.path}/ban_nhap_giao/A/1-1');
    final file = (await dir.list().cast<File>().toList()).single;
    final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    j['lucLuu'] = DateTime.now()
        .subtract(const Duration(days: 8))
        .toIso8601String();
    await file.writeAsString(jsonEncode(j));
    expect(await BanNhapService.doc('A', 1, true), isNull);
    await file.writeAsString('{broken');
    await expectLater(BanNhapService.doc('A', 1, true), throwsFormatException);
  });
  test('Chỉ giữ hai thế hệ và hàng đợi vẫn lưu được sau lỗi đầu vào', () async {
    await expectLater(
      BanNhapService.luu('A', 1, true, ghiChu: List.filled(501, 'x').join()),
      throwsFormatException,
    );
    for (final note in ['một', 'hai', 'ba']) {
      await BanNhapService.luu('A', 1, true, ghiChu: note);
    }
    final dir = Directory('${root.path}/ban_nhap_giao/A/1-1');
    expect((await dir.list().toList()).length, 2);
    expect((await BanNhapService.doc('A', 1, true))!.ghiChu, 'ba');
  });

  test('Kho đầy không ghi đè nháp đang có', () async {
    await BanNhapService.luu('A', 1, true, ghiChu: 'Giữ lại');
    final padding = File('${root.path}/ban_nhap_giao/A/quota-test.json');
    final handle = await padding.open(mode: FileMode.write);
    await handle.truncate(50 * 1024 * 1024);
    await handle.close();
    await expectLater(
      BanNhapService.luu('A', 1, true, ghiChu: 'Mới'),
      throwsStateError,
    );
    expect((await BanNhapService.doc('A', 1, true))!.ghiChu, 'Giữ lại');
  });
}
