import 'dart:async';
import 'dart:convert';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/models/cod.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    ApiService.datLaiGioKiemThu();
    ApiService.token = null;
    ApiService.taoClientKiemThu = null;
  });
  test('COD đơn sai không biến thành 0 hoặc làm tròn', () {
    for (final x in [
      null,
      'sai',
      '',
      -1,
      double.nan,
      double.infinity,
      150000.75,
    ]) {
      expect(() => DonHang.fromJson({'tien_cod': x}), throwsFormatException);
    }
    expect(DonHang.fromJson({'tien_cod': '150000.00'}).tienCod, 150000);
    expect(DonHang.fromJson({'tien_cod': 0}).tienCod, 0);
  });
  test(
    'Phiếu không nhận nộp âm, tiền quá hai chữ số lẻ; chênh lệch âm vẫn hợp lệ',
    () {
      final j = {
        'ngay': '2026-12-20',
        'tong_cod': 100000,
        'da_nop': 50000,
        'chenh_lech': -50000,
        'trang_thai': 'CO_CHENH_LECH',
      };
      expect(PhieuCod.fromJson(j).chenhLech, -50000);
      for (final key in ['tong_cod', 'da_nop']) {
        expect(() => PhieuCod.fromJson({...j, key: -1}), throwsFormatException);
      }
      expect(
        () => PhieuCod.fromJson({...j, 'tong_cod': 1.001}),
        throwsFormatException,
      );
    },
  );
  test(
    'Timeout PATCH là chưa rõ, không tự retry và GET kiểm tra đúng đơn',
    () async {
      ApiService.token = 'test';
      var patches = 0;
      ApiService.taoClientKiemThu = () => MockClient((r) async {
        if (r.method == 'PATCH') {
          patches++;
          throw TimeoutException('test');
        }
        return http.Response(
          jsonEncode({'id': 15, 'tien_cod': 0, 'trang_thai': 'THANH_CONG'}),
          200,
        );
      });
      await expectLater(
        ApiService.ketThucGiaoHang(
          15,
          thanhCong: true,
          anhUrl: 'https://storage.test/test.png',
        ),
        throwsA(isA<KetQuaChuaRo>()),
      );
      expect((await ApiService.layChiTietDon(15)).trangThai, 'THANH_CONG');
      expect(patches, 1);
      await expectLater(ApiService.layChiTietDon(16), throwsException);
    },
  );
  test('429 tôn trọng Retry-After và chặn gọi dồn tại client', () async {
    var calls = 0;
    ApiService.token = 'test';
    ApiService.taoClientKiemThu = () => MockClient((_) async {
      calls++;
      return http.Response('{}', 429, headers: {'retry-after': '120'});
    });
    await expectLater(ApiService.layDonCuaToi(), throwsA(isA<MayChuGioiHan>()));
    await expectLater(ApiService.layDonCuaToi(), throwsA(isA<MayChuGioiHan>()));
    expect(calls, 1);
  });
}
