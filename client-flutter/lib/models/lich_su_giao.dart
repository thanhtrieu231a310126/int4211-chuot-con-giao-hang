import 'ly_do_hien_thi.dart';

class MocGiaoHang {
  final String trangThai, nguoiCapNhat, ghiChu, lyDo, anhUrl;
  final DateTime thoiDiem;
  MocGiaoHang.fromJson(Map<String, dynamic> j)
    : trangThai = j['trang_thai'] as String,
      nguoiCapNhat = (j['ten_nguoi_cap_nhat'] ?? '').toString(),
      ghiChu = (j['ghi_chu'] ?? '').toString(),
      lyDo = (j['ly_do'] ?? '').toString(),
      anhUrl = (j['anh_url'] ?? '').toString(),
      thoiDiem = DateTime.parse(j['thoi_diem'] as String);

  String get lyDoHienThi => LyDoHienThi.moTa(lyDo);
  String get ghiChuHienThi => LyDoHienThi.ghiChu(ghiChu);

  String get tenTrangThai => switch (trangThai) {
    'CHUA_GAN' => 'Chưa gán',
    'DA_GAN' => 'Đã gán',
    'DA_LAY_HANG' => 'Đã lấy hàng',
    'DANG_GIAO' => 'Đang giao',
    'THANH_CONG' => 'Giao thành công',
    'THAT_BAI' => 'Giao thất bại',
    'CHO_GIAO_LAI' => 'Chờ giao lại',
    'DA_HOAN_TRA' => 'Đã hoàn trả',
    'DA_HUY' => 'Đã hủy',
    _ => 'Trạng thái chưa xác định',
  };
  String get gioVietNam {
    final d = thoiDiem.toUtc().add(const Duration(hours: 7));
    String hai(int n) => n.toString().padLeft(2, '0');
    return '${hai(d.day)}/${hai(d.month)}/${d.year} ${hai(d.hour)}:${hai(d.minute)} (giờ Việt Nam)';
  }
}
