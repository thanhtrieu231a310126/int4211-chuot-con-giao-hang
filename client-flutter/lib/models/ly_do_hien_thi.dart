// Chỉ chuẩn hóa những mô tả danh mục cũ đã biết; không đoán dấu cho nội dung tự do.
class LyDoHienThi {
  static String moTa(String raw, {String? ma}) {
    final text = raw.trim();
    if (ma != null) {
      final pair = seed[ma];
      return pair != null && text == pair.$1 ? pair.$2 : raw;
    }
    for (final pair in seed.values) {
      if (text == pair.$1) return pair.$2;
    }
    return raw;
  }

  static String ghiChu(String raw) {
    // Backend cũ thêm [MA_LY_DO] mô tả vào đầu ghi chú.
    final match = RegExp(r'^\[([A-Z_]+)\] ([^\r\n]*)([\s\S]*)$')
        .firstMatch(raw);
    if (match == null) return raw;
    final pair = seed[match[1]];
    if (pair == null || match[2]!.trim() != pair.$1) return raw;
    return '${pair.$2}${match[3]}';
  }

  static const seed = {
    'KHONG_LIEN_LAC': (
      'Khong lien lac duoc voi nguoi nhan sau 3 lan goi',
      'Không liên lạc được với người nhận sau 3 lần gọi',
    ),
    'KHACH_TU_CHOI': (
      'Khach hang tu choi nhan hang',
      'Khách hàng từ chối nhận hàng',
    ),
    'SAI_DIA_CHI': (
      'Dia chi giao hang khong chinh xac hoac khong tim thay',
      'Địa chỉ giao hàng không chính xác hoặc không tìm thấy',
    ),
    'HEN_LAI_NGAY': (
      'Khach hen giao lai vao khung gio khac',
      'Khách hẹn giao lại vào khung giờ khác',
    ),
    'HU_HONG_HANG': (
      'Hang hoa bi hu hong trong qua trinh van chuyen',
      'Hàng hóa bị hư hỏng trong quá trình vận chuyển',
    ),
  };
}
