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
  if (so == null ||
      !so.isFinite ||
      so.abs() > 9000000000000 ||
      (so * 100 - (so * 100).round()).abs() > 0.001) {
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
      trangThai = j['trang_thai'] as String {
    if (tong < 0 ||
        daNop < 0 ||
        !['CHO_DOI_SOAT', 'DA_KHOP', 'CO_CHENH_LECH'].contains(trangThai)) {
      throw const FormatException('Phiếu COD không hợp lệ');
    }
  }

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
      lucGiao = DateTime.tryParse((j['luc_giao'] ?? '').toString()) {
    if (tien < 0) throw const FormatException('Tiền COD không hợp lệ');
  }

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

// Số còn giữ là kết quả nghiệp vụ từ backend, không cộng/trừ lại tại client.
class CodConGiuNgay {
  final String ngay;
  final num tong, conGiu;
  final int soDon;
  final String? trangThaiPhieu;
  final num? daNop;
  CodConGiuNgay.fromJson(Map<String, dynamic> j)
    : ngay = _ngay(j['ngay']),
      tong = _so(j['tong_cod']),
      conGiu = _so(j['con_giu']),
      soDon = j['so_don'] as int,
      trangThaiPhieu = j['trang_thai_phieu'] as String?,
      daNop = j['da_nop'] == null ? null : _so(j['da_nop']) {
    if (tong < 0 ||
        conGiu <= 0 ||
        soDon < 0 ||
        (daNop != null && daNop! < 0) ||
        ![null, 'CHO_DOI_SOAT', 'CO_CHENH_LECH'].contains(trangThaiPhieu)) {
      throw const FormatException('COD còn giữ theo ngày không hợp lệ');
    }
  }
}

class CodDangGiu {
  final num tongDangGiu;
  final int soNgay;
  final List<CodConGiuNgay> theoNgay;
  CodDangGiu.fromJson(Map<String, dynamic> j)
    : tongDangGiu = _so(j['tongDangGiu']),
      soNgay = j['soNgay'] as int,
      theoNgay = (j['theoNgay'] as List)
          .map((e) => CodConGiuNgay.fromJson(Map<String, dynamic>.from(e)))
          .toList() {
    if (tongDangGiu < 0 ||
        soNgay < 0 ||
        soNgay != theoNgay.length ||
        theoNgay.map((e) => e.ngay).toSet().length != soNgay ||
        (soNgay == 0 && tongDangGiu != 0) ||
        (soNgay > 0 && tongDangGiu <= 0)) {
      throw const FormatException('Tổng COD còn giữ không hợp lệ');
    }
  }
}
