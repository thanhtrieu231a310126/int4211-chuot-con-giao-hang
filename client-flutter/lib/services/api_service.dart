import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/don_hang.dart';
import '../models/cod.dart';
import '../models/lich_su_giao.dart';

class PhienDangNhapHetHan implements Exception {
  @override
  String toString() =>
      'Phiên đăng nhập đã hết hạn. Bạn vui lòng đăng nhập lại.';
}

class KhongDuQuyen implements Exception {
  final String thongBao;
  KhongDuQuyen(this.thongBao);
  @override
  String toString() => thongBao;
}

// Kết quả có thể đã được máy chủ ghi: không tự gửi lại PATCH.
class KetQuaChuaRo implements Exception {
  final String thongBao;
  KetQuaChuaRo(this.thongBao);
  @override
  String toString() => thongBao;
}

class MayChuGioiHan implements Exception {
  final DateTime den;
  MayChuGioiHan(this.den);
  @override
  String toString() {
    final giay = den
        .difference(ApiService.gioHienTai)
        .inSeconds
        .clamp(1, 86400);
    return 'Máy chủ đang giới hạn yêu cầu. Hãy thử lại sau khoảng $giay giây.';
  }
}

class ApiService {
  static String? token;
  static DateTime? _choDen;
  @visibleForTesting
  static void datLaiGioKiemThu() {
    _choDen = null;
    _gioPhanHoi = null;
    _demGio = null;
  }

  static DateTime? _gioPhanHoi;
  static Stopwatch? _demGio;
  static bool get coGioMayChu => _gioPhanHoi != null;
  static DateTime get gioHienTai => _gioPhanHoi == null
      ? DateTime.now().toUtc()
      : _gioPhanHoi!.add(_demGio!.elapsed);

  @visibleForTesting
  static http.Client Function()? taoClientKiemThu;

  static Future<http.Response> _request(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    String? body,
  }) async {
    final req = http.Request(method, uri);
    if (headers != null) req.headers.addAll(headers);
    if (body != null) req.body = body;
    final client = taoClientKiemThu?.call() ?? http.Client();
    try {
      return await (() async => http.Response.fromStream(
        await client.send(req),
      ))().timeout(_thoiGianCho);
    } finally {
      client.close();
    }
  }

  static const khoaToken = 'chuotcon.shipper.token';

  static Future<void> dangXuat() async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(khoaToken)) {
      throw Exception('Chưa xóa được phiên đã lưu. Bạn hãy thử đăng xuất lại.');
    }
  }

  static Future<bool> khoiPhucPhien() async {
    final prefs = await SharedPreferences.getInstance();
    final daLuu = prefs.get(khoaToken);
    if (daLuu is! String || daLuu.trim().isEmpty) {
      await dangXuat();
      return false;
    }
    token = daLuu;
    try {
      // Máy chủ xác nhận token và vai trò trước khi mở màn đơn.
      await layTrangThaiNhanDon();
      return true;
    } on KhongDuQuyen {
      await dangXuat();
      return false;
    } on PhienDangNhapHetHan {
      return false;
    } catch (_) {
      rethrow; // Mất mạng: giữ phiên để người dùng thử lại.
    }
  }

  static Future<CodDangGiu> layCodDangGiu() async {
    if (token == null) throw PhienDangNhapHetHan();
    final uri = Uri.parse('${ApiConfig.baseUrl}/shipper/toi/cod/dang-giu');
    final res = await _goi(() => _request('GET', uri, headers: _header()));
    try {
      return CodDangGiu.fromJson(Map<String, dynamic>.from(_docJson(res)));
    } catch (_) {
      throw Exception('Chưa đọc được tổng COD còn giữ. Bạn hãy tải lại.');
    }
  }

  static Future<TongQuanCod> layCod({String? ngay}) async {
    if (token == null) throw PhienDangNhapHetHan();
    final uri = Uri.parse('${ApiConfig.baseUrl}/shipper/toi/cod')
        .replace(queryParameters: ngay == null ? null : {'ngay': ngay});
    final res = await _goi(() => _request('GET', uri, headers: _header()));
    try {
      final data = TongQuanCod.fromJson(
        Map<String, dynamic>.from(_docJson(res)),
      );
      if (ngay != null && data.ngay != ngay) throw const FormatException();
      return data;
    } catch (_) {
      throw Exception(
        'Chưa đọc được dữ liệu COD. Bạn hãy tải lại hoặc báo nhóm kiểm tra.',
      );
    }
  }

  // render free khoi dong lai cham nen de timeout 60s
  static const _thoiGianCho = Duration(seconds: 60);

  static Map<String, String> _header() => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  // POST /auth/dang-nhap
  static Future<void> dangNhap(String email, String matKhau) async {
    await dangXuat();
    final res = await _goi(
      () => _request(
        'POST',
        Uri.parse(ApiConfig.baseUrl + ApiConfig.dangNhap),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'matKhau': matKhau}),
      ),
      canDangNhap: false,
    );
    final data = _docJson(res);
    final tokenMoi = data['token'];
    if (tokenMoi is! String || tokenMoi.trim().isEmpty) {
      throw Exception('Máy chủ chưa xác nhận đăng nhập. Bạn vui lòng thử lại.');
    }
    if (data['nguoiDung'] is! Map || data['nguoiDung']['vaiTro'] != 'SHIPPER') {
      throw Exception(
        'Ứng dụng này dành cho tài khoản Shipper. Bạn vui lòng dùng đúng tài khoản.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(khoaToken, tokenMoi)) {
      throw Exception('Chưa lưu được phiên đăng nhập. Bạn vui lòng thử lại.');
    }
    token = tokenMoi;
  }

  // GET /shipper/toi/don
  static Future<List<DonHang>> layDonCuaToi() async {
    if (token == null) throw PhienDangNhapHetHan();
    final res = await _goi(
      () => _request(
        'GET',
        Uri.parse(ApiConfig.baseUrl + ApiConfig.donCuaToi),
        headers: _header(),
      ),
    );
    try {
      final data = _docJson(res);
      final List ds = data;
      return ds
          .map((e) => DonHang.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      throw Exception('Dữ liệu đơn từ backend không đúng định dạng');
    }
  }

  static Future<DonHang> layChiTietDon(int donId) async {
    if (token == null) throw PhienDangNhapHetHan();
    if (donId <= 0) throw const FormatException('Mã đơn không hợp lệ');
    final res = await _goi(
      () => _request(
        'GET',
        Uri.parse('${ApiConfig.baseUrl}/don-giao/$donId'),
        headers: _header(),
      ),
    );
    try {
      final data = Map<String, dynamic>.from(_docJson(res));
      final don = DonHang.fromJson(data);
      if (don.id != donId) throw const FormatException();
      return don;
    } catch (_) {
      throw Exception(
        'Chưa đọc được thông tin đơn mới nhất. Hãy tải lại trước khi thao tác.',
      );
    }
  }

  static Future<List<MocGiaoHang>> layLichSuGiao(int donId) async {
    if (token == null) throw PhienDangNhapHetHan();
    if (donId <= 0) throw Exception('Đơn chưa có mã hợp lệ để xem lịch sử.');
    final res = await _goi(
      () => _request(
        'GET',
        Uri.parse('${ApiConfig.baseUrl}/don-giao/$donId'),
        headers: _header(),
      ),
    );
    try {
      final data = Map<String, dynamic>.from(_docJson(res));
      if (data['id'] != donId) throw const FormatException();
      return (data['lichSu'] as List)
          .map((e) => MocGiaoHang.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      throw Exception('Chưa đọc được lịch sử giao hàng. Bạn hãy tải lại.');
    }
  }

  static bool _docNhanDon(http.Response res) {
    try {
      final giaTri = _docJson(res)['nhan_don'];
      if (giaTri is! bool) throw const FormatException();
      return giaTri;
    } catch (_) {
      throw Exception(
        'Chưa đọc được trạng thái nhận đơn. Bạn hãy tải lại trạng thái.',
      );
    }
  }

  static Future<bool> layTrangThaiNhanDon() async {
    if (token == null) throw PhienDangNhapHetHan();
    final res = await _goi(
      () => _request(
        'GET',
        Uri.parse('${ApiConfig.baseUrl}/shipper/toi'),
        headers: _header(),
      ),
    );
    return _docNhanDon(res);
  }

  static Future<bool> doiTrangThaiNhanDon(bool nhanDon) async {
    if (token == null) throw PhienDangNhapHetHan();
    final res = await _goi(
      () => _request(
        'PATCH',
        Uri.parse('${ApiConfig.baseUrl}/shipper/toi/trang-thai'),
        headers: _header(),
        body: jsonEncode({'nhanDon': nhanDon}),
      ),
    );
    final daNhan = _docNhanDon(res);
    if (daNhan != nhanDon) {
      throw Exception(
        'Máy chủ chưa xác nhận thay đổi. Bạn hãy tải lại trạng thái nhận đơn.',
      );
    }
    return daNhan;
  }

  // Hai buoc dau cua luong giao hang, chua ket thuc don.
  static Future<DonHang> capNhatTienTrinh(int donId, String trangThai) async {
    if (token == null) throw PhienDangNhapHetHan();
    if (donId <= 0 || !['DA_LAY_HANG', 'DANG_GIAO'].contains(trangThai)) {
      throw Exception(
        'Thông tin cập nhật đơn không hợp lệ. Bạn vui lòng tải lại danh sách.',
      );
    }
    final res = await _goi(
      () => _request(
        'PATCH',
        Uri.parse('${ApiConfig.baseUrl}/don-giao/$donId/trang-thai'),
        headers: _header(),
        body: jsonEncode({'trangThai': trangThai}),
      ),
      thayDoiDon: true,
    );
    try {
      final don = DonHang.fromJson(Map<String, dynamic>.from(_docJson(res)));
      if (don.id != donId || don.trangThai != trangThai) {
        throw const FormatException();
      }
      return don;
    } catch (_) {
      throw KetQuaChuaRo(
        'Chưa xác định được trạng thái đơn sau cập nhật. Bạn hãy quay lại danh sách để tải lại.',
      );
    }
  }

  static Future<List<LyDoThatBai>> layLyDoThatBai() async {
    if (token == null) throw PhienDangNhapHetHan();
    final res = await _goi(
      () => _request(
        'GET',
        Uri.parse('${ApiConfig.baseUrl}/ly-do-that-bai'),
        headers: _header(),
      ),
    );
    try {
      final data = _docJson(res) as List;
      return data
          .map(
            (e) => LyDoThatBai(
              e['id'] as int,
              e['mo_ta'] as String,
              ma: (e['ma'] ?? '').toString(),
            ),
          )
          .toList();
    } catch (_) {
      throw Exception('Chưa đọc được danh sách lý do. Bạn vui lòng tải lại.');
    }
  }

  static const gioiHanAnh = 5 * 1024 * 1024;

  static String dinhDangAnh(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > gioiHanAnh) {
      throw Exception(
        'Ảnh phải có dữ liệu và không vượt quá 5 MB. Bạn hãy chụp lại.',
      );
    }
    if (bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255) {
      return 'jpeg';
    }
    if (bytes.length >= 8 &&
        bytes.take(8).join(',') == '137,80,78,71,13,10,26,10') {
      return 'png';
    }
    if (bytes.length >= 12 &&
        ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
        ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP') {
      return 'webp';
    }
    throw Exception(
      'Ảnh chưa đúng định dạng jpg, png hoặc webp. Bạn hãy chụp lại.',
    );
  }

  static Future<String> taiAnhBangChung(Uint8List bytes) async {
    if (token == null) throw PhienDangNhapHetHan();
    final loai = dinhDangAnh(bytes);
    final req =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/upload/anh'),
          )
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(
            http.MultipartFile.fromBytes(
              'anh',
              bytes,
              filename: 'bang-chung.${loai == 'jpeg' ? 'jpg' : loai}',
              contentType: MediaType('image', loai),
            ),
          );
    final res = await _goi(() async {
      final client = taoClientKiemThu?.call() ?? http.Client();
      try {
        return await (() async => http.Response.fromStream(
          await client.send(req),
        ))().timeout(_thoiGianCho);
      } finally {
        client.close();
      }
    });
    try {
      final url = _docJson(res)['anhUrl'] as String;
      final uri = Uri.parse(url);
      if (uri.scheme != 'https' || uri.host.isEmpty) {
        throw const FormatException();
      }
      return url;
    } catch (_) {
      throw Exception(
        'Máy chủ chưa trả về đường dẫn ảnh hợp lệ. Bạn vui lòng thử lại.',
      );
    }
  }

  static Future<DonHang> ketThucGiaoHang(
    int donId, {
    required bool thanhCong,
    required String anhUrl,
    int? lyDoId,
    String ghiChu = '',
  }) async {
    if (token == null) throw PhienDangNhapHetHan();
    if (donId <= 0 ||
        anhUrl.isEmpty ||
        (!thanhCong && (lyDoId == null || lyDoId <= 0)) ||
        ghiChu.length > 500) {
      throw Exception(
        'Bạn cần có ảnh bằng chứng, chọn lý do khi thất bại và ghi chú tối đa 500 ký tự.',
      );
    }
    final trangThai = thanhCong ? 'THANH_CONG' : 'THAT_BAI';
    final res = await _goi(
      () => _request(
        'PATCH',
        Uri.parse('${ApiConfig.baseUrl}/don-giao/$donId/trang-thai'),
        headers: _header(),
        body: jsonEncode({
          'trangThai': trangThai,
          'anhUrl': anhUrl,
          if (!thanhCong) 'lyDoId': lyDoId,
          if (ghiChu.trim().isNotEmpty) 'ghiChu': ghiChu.trim(),
        }),
      ),
      thayDoiDon: true,
    );
    try {
      final don = DonHang.fromJson(Map<String, dynamic>.from(_docJson(res)));
      if (don.id != donId || don.trangThai != trangThai) {
        throw const FormatException();
      }
      return don;
    } catch (_) {
      throw KetQuaChuaRo(
        'Chưa xác định được kết quả giao hàng. Bạn hãy quay lại danh sách để tải lại.',
      );
    }
  }

  static Future<http.Response> _goi(
    Future<http.Response> Function() yeuCau, {
    bool canDangNhap = true,
    bool thayDoiDon = false,
  }) async {
    if (_choDen != null && gioHienTai.isBefore(_choDen!)) {
      throw MayChuGioiHan(_choDen!);
    }
    final http.Response res;
    try {
      res = await yeuCau().timeout(_thoiGianCho);
    } on TimeoutException {
      if (thayDoiDon) {
        throw KetQuaChuaRo(
          'Chưa nhận được kết quả từ máy chủ. Hãy kiểm tra trạng thái trước khi gửi lại.',
        );
      }
      throw Exception(
        'Máy chủ đang khởi động hoặc quá chậm, đợi 1 lát rồi thử lại',
      );
    } catch (_) {
      if (thayDoiDon) {
        throw KetQuaChuaRo(
          'Kết nối gián đoạn khi cập nhật đơn. Hãy kiểm tra trạng thái trước khi gửi lại.',
        );
      }
      throw Exception('Không kết nối được máy chủ, kiểm tra mạng');
    }
    final date = res.headers['date'];
    if (date != null) {
      try {
        _gioPhanHoi = parseHttpDate(date).toUtc();
        _demGio = Stopwatch()..start();
      } catch (_) {
        /* Không dùng header sai làm hỏng request. */
      }
    }
    if (res.statusCode == 429) {
      final retry = res.headers['retry-after'];
      var seconds = int.tryParse(retry ?? '') ?? 60;
      if (int.tryParse(retry ?? '') == null && retry != null) {
        try {
          seconds = parseHttpDate(retry).difference(gioHienTai).inSeconds;
        } catch (_) {}
      }
      _choDen = gioHienTai.add(Duration(seconds: seconds.clamp(1, 86400)));
      throw MayChuGioiHan(_choDen!);
    }
    if (res.statusCode == 401 && canDangNhap) {
      await dangXuat();
      throw PhienDangNhapHetHan();
    }
    if (res.statusCode == 403) throw KhongDuQuyen(_docLoi(res));
    if (thayDoiDon && (res.statusCode >= 500 || res.statusCode == 409)) {
      throw KetQuaChuaRo(
        res.statusCode == 409
            ? '${_docLoi(res)}. Bạn hãy quay lại danh sách để tải lại trạng thái mới nhất.'
            : _docLoi(res),
      );
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      if (res.statusCode == 409) {
        throw Exception(
          '${_docLoi(res)}. Bạn hãy quay lại danh sách để tải lại trạng thái mới nhất.',
        );
      }
      throw Exception(_docLoi(res));
    }
    return res;
  }

  static dynamic _docJson(http.Response res) =>
      jsonDecode(utf8.decode(res.bodyBytes));

  static String _docLoi(http.Response res) {
    try {
      final d = _docJson(res);
      return (d['loi'] ?? d['message'] ?? d['error'] ?? 'Lỗi ${res.statusCode}')
          .toString();
    } catch (_) {
      return 'Lỗi ${res.statusCode}';
    }
  }
}

class LyDoThatBai {
  final int id;
  final String moTa;
  final String ma;
  const LyDoThatBai(this.id, this.moTa, {this.ma = ''});

  // Chỉ bổ sung dấu cho đúng các mô tả seed cũ. Giữ mô tả mới từ backend.
  String get moTaHienThi {
    final mau = _moTaSeed[ma];
    return mau != null && moTa.trim() == mau.$1 ? mau.$2 : moTa;
  }

  static const _moTaSeed = {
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
