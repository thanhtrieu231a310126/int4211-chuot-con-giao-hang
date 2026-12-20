import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'api_service.dart';

class BanNhapGiao {
  final Uint8List? anh;
  final String ghiChu;
  final int? lyDo;
  final bool chuaRo;
  BanNhapGiao(this.anh, this.ghiChu, this.lyDo, this.chuaRo);
}

// Bản nháp thuộc tài khoản + đơn + loại kết quả. Không dùng claim để cấp quyền.
class BanNhapService {
  @visibleForTesting
  static bool boQuaTrongKiemThu = false;
  @visibleForTesting
  static Future<Directory> Function()? thuMucKiemThu;
  static Future<void> _hangDoi = Future.value();
  static int _so = 0;
  static String? chuSoHuu(String? token) {
    if (token == null || token.isEmpty) return null;
    var owner = token; // Token không phải JWT: chỉ khôi phục trong cùng phiên.
    try {
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
      ) as Map;
      final id = claims['sub'] ?? claims['id'] ?? claims['nguoiDungId'];
      if ((id is String || id is int) && id.toString().trim().isNotEmpty) {
        owner = 'user:$id';
      }
    } catch (_) {
      /* Không ghi token vào tên tệp hay log. */
    }
    return sha256.convert(utf8.encode('chuotcon:$owner')).toString();
  }

  static Future<Directory> _dir(String owner, int id, bool thanhCong) async {
    final root =
        await (thuMucKiemThu?.call() ?? getApplicationSupportDirectory());
    return Directory(
      '${root.path}/ban_nhap_giao/$owner/$id-${thanhCong ? 1 : 0}',
    );
  }

  static Future<BanNhapGiao?> doc(String? owner, int id, bool thanhCong) async {
    if (boQuaTrongKiemThu || owner == null || id <= 0) return null;
    await _hangDoi;
    final dir = await _dir(owner, id, thanhCong);
    if (!await dir.exists()) return null;
    final files = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.json'))
        .cast<File>()
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    var coLoi = false;
    for (final f in files) {
      try {
        if (await f.length() > 8 * 1024 * 1024) continue;
        final j = jsonDecode(await f.readAsString()) as Map;
        final time = DateTime.parse(j['lucLuu'] as String);
        if (DateTime.now().difference(time) > const Duration(days: 7)) continue;
        final anh = j['anh'] == null ? null : base64Decode(j['anh'] as String);
        if (anh != null) ApiService.dinhDangAnh(anh);
        final note = j['ghiChu'] as String;
        if (note.length > 500) continue;
        return BanNhapGiao(anh, note, j['lyDo'] as int?, j['chuaRo'] == true);
      } catch (_) {
        coLoi = true; // Thử thế hệ trước nếu app bị tắt giữa lúc ghi.
      }
    }
    if (coLoi) throw const FormatException('Không đọc được bản nháp');
    return null;
  }

  static Future<void> luu(
    String? owner,
    int id,
    bool thanhCong, {
    Uint8List? anh,
    required String ghiChu,
    int? lyDo,
    bool chuaRo = false,
  }) {
    if (boQuaTrongKiemThu) return Future.value();
    final task = _hangDoi.then((_) async {
      if (owner == null || id <= 0) {
        throw StateError('Không xác định được tài khoản lưu nháp');
      }
      if (ghiChu.length > 500) throw const FormatException('Ghi chú quá dài');
      if (anh != null) ApiService.dinhDangAnh(anh);
      final dir = await _dir(owner, id, thanhCong);
      await dir.create(recursive: true);
      var total = 0;
      await for (final entry in dir.parent.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entry is! File || !entry.path.endsWith('.json')) continue;
        final stat = await entry.stat();
        if (DateTime.now().difference(stat.modified) >
            const Duration(days: 7)) {
          await entry.delete();
        } else {
          total += stat.size;
        }
      }
      final size = (anh?.length ?? 0) * 4 ~/ 3 + ghiChu.length * 4 + 1024;
      if (total + size > 50 * 1024 * 1024) {
        throw StateError('Kho bản nháp đã đầy');
      }
      final file = File(
        '${dir.path}/${DateTime.now().microsecondsSinceEpoch}-${_so++}.json',
      );
      await file.writeAsString(
        jsonEncode({
          'lucLuu': DateTime.now().toUtc().toIso8601String(),
          'ghiChu': ghiChu,
          'lyDo': lyDo,
          'anh': anh == null ? null : base64Encode(anh),
          'chuaRo': chuaRo,
        }),
        flush: true,
      );
      final files = await dir
          .list()
          .where((e) => e is File && e.path.endsWith('.json'))
          .cast<File>()
          .toList();
      files.sort((a, b) => b.path.compareTo(a.path));
      // Giữ bản trước để phục hồi khi tệp mới nhất bị gián đoạn.
      for (final old in files.skip(2)) {
        await old.delete();
      }
    });
    _hangDoi = task.catchError((Object _) {});
    return task;
  }

  static Future<void> xoa(String? owner, int id, bool thanhCong) {
    if (boQuaTrongKiemThu) return Future.value();
    final task = _hangDoi.then((_) async {
      if (owner == null || id <= 0) return;
      final dir = await _dir(owner, id, thanhCong);
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    _hangDoi = task.catchError((Object _) {});
    return task;
  }
}
