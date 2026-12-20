String ngayCod(DateTime ngay) =>
    '${ngay.year}-${ngay.month.toString().padLeft(2, '0')}-${ngay.day.toString().padLeft(2, '0')}';

String hienNgayCod(String ngay) => ngay.split('-').reversed.join('/');

String tienCod(num tien) {
  final phan = tien.toStringAsFixed(2).split('.');
  final nguyen = phan[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '$nguyen${phan[1] == '00' ? '' : ',${phan[1]}'} đ';
}

num _so(dynamic value) {
  final so = value is num ? value : num.tryParse(value.toString());
  if (so == null || !so.isFinite) {
    throw const FormatException('Số tiền không hợp lệ');
  }
  return so;
}

String _ngay(dynamic value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Ngày không hợp lệ');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null || ngayCod(parsed) != value) {
    throw const FormatException('Ngày không hợp lệ');
  }
  return value;
}

class PhieuCod {
  final String ngay;
  final num tong, daNop, chenhLech;
  final String trangThai;

  PhieuCod.fromJson(Map<String, dynamic> j)
    : ngay = _ngay(j['ngay']),
      tong = _so(j['tong_cod']),
      daNop = _so(j['da_nop']),
      chenhLech = _so(j['chenh_lech']),
      trangThai = j['trang_thai'] as String;

  String get tenTrangThai => switch (trangThai) {
    'CHO_DOI_SOAT' => 'Chờ đối soát',
    'DA_KHOP' => 'Đã khớp',
    'CO_CHENH_LECH' => 'Có chênh lệch',
    _ => 'Trạng thái chưa xác định',
  };
}

class DonCod {
  final String maDon, nguoiNhan, phuongXa;
  final num tien;
  final DateTime? lucGiao;
  DonCod.fromJson(Map<String, dynamic> j)
    : maDon = j['ma_van_don'] as String,
      nguoiNhan = j['nguoi_nhan'] as String,
      phuongXa = (j['phuong_xa'] ?? '').toString(),
      tien = _so(j['tien_cod']),
      lucGiao = DateTime.tryParse((j['luc_giao'] ?? '').toString());

  String get gioGiao {
    final gio = lucGiao?.toUtc().add(const Duration(hours: 7));
    if (gio == null) return 'Chưa có giờ giao';
    return '${gio.hour.toString().padLeft(2, '0')}:${gio.minute.toString().padLeft(2, '0')} (giờ Việt Nam)';
  }
}

class TongQuanCod {
  final String ngay;
  final num tong;
  final int soDon;
  final bool daDoiSoat;
  final PhieuCod? phieu;
  final List<DonCod> don;
  final List<PhieuCod> lichSu;

  num get daNopXacNhan {
    final p = phieu;
    if (p == null ||
        p.ngay != ngay ||
        !daDoiSoat ||
        !['DA_KHOP', 'CO_CHENH_LECH'].contains(p.trangThai)) {
      return 0;
    }
    return p.daNop;
  }

  num get dangGiu => (tong - daNopXacNhan).clamp(0, double.infinity);
  num get nopDu => (daNopXacNhan - tong).clamp(0, double.infinity);

  TongQuanCod.fromJson(Map<String, dynamic> j)
    : ngay = _ngay(j['ngay']),
      tong = _so(j['tongCod']),
      soDon = j['soDon'] as int,
      daDoiSoat = j['daDoiSoat'] as bool,
      phieu = j['phieu'] == null
          ? null
          : PhieuCod.fromJson(Map<String, dynamic>.from(j['phieu'])),
      don = (j['don'] as List)
          .map((e) => DonCod.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      lichSu = (j['lichSuDoiSoat'] as List)
          .map((e) => PhieuCod.fromJson(Map<String, dynamic>.from(e)))
          .toList() {
    if (soDon < 0 || tong < 0 || soDon != don.length) {
      throw const FormatException('Thống kê không hợp lệ');
    }
  }
}
