import '../widgets/phan_vung.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/don_hang.dart';
import '../services/api_service.dart';
import '../services/ban_nhap_service.dart';

class KetQuaGiaoScreen extends StatefulWidget {
  final DonHang don;
  final bool thanhCong;
  final Future<XFile?> Function()? chupAnh;

  const KetQuaGiaoScreen({
    super.key,
    required this.don,
    required this.thanhCong,
    this.chupAnh,
  });

  @override
  State<KetQuaGiaoScreen> createState() => _KetQuaGiaoScreenState();
}

class _KetQuaGiaoScreenState extends State<KetQuaGiaoScreen>
    with WidgetsBindingObserver {
  final _ghiChu = TextEditingController();
  Uint8List? _anh;
  String? _anhUrl;
  int _doiAnh = 0;
  List<LyDoThatBai>? _lyDo;
  int? _lyDoId;
  bool _dangXuLy = false;
  bool _dangTaiLyDo = false;
  String? _loi;
  String? _loiNhap;
  String? _chuNhap;
  Timer? _henLuu;
  bool _canThoat = false;
  bool _canKiemTra = false;
  bool _dangKhoiPhuc = true;
  bool get _coNhap =>
      _anh != null ||
      _ghiChu.text.trim().isNotEmpty ||
      _lyDoId != null ||
      _canKiemTra;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chuNhap = BanNhapService.chuSoHuu(ApiService.token);
    _ghiChu.addListener(_henLuuNhap);
    _khoiPhucNhap();
    if (!widget.thanhCong) _taiLyDo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _henLuu?.cancel();
    _ghiChu.removeListener(_henLuuNhap);
    _ghiChu.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      unawaited(_luuNhap());
    }
  }

  void _henLuuNhap() {
    if (_dangKhoiPhuc || _canThoat) return;
    if (mounted) setState(() {});
    _henLuu?.cancel();
    _henLuu = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_luuNhap()),
    );
  }

  Future<bool> _luuNhap() async {
    if (_dangKhoiPhuc || _canThoat) return true;
    _henLuu?.cancel();
    try {
      if (_coNhap) {
        await BanNhapService.luu(
          _chuNhap,
          widget.don.id,
          widget.thanhCong,
          anh: _anh,
          ghiChu: _ghiChu.text,
          lyDo: _lyDoId,
          chuaRo: _canKiemTra,
        );
      } else {
        await BanNhapService.xoa(_chuNhap, widget.don.id, widget.thanhCong);
      }
      if (mounted && _loiNhap != null) setState(() => _loiNhap = null);
      return true;
    } catch (_) {
      if (mounted) {
        setState(
          () => _loiNhap = 'Chưa lưu được bản nháp trên thiết bị. Hãy giữ màn hình này và thử lại.',
        );
      }
      return false;
    }
  }

  Future<void> _khoiPhucNhap() async {
    try {
      final nhap = await BanNhapService.doc(
        _chuNhap,
        widget.don.id,
        widget.thanhCong,
      );
      if (!mounted || _coNhap || nhap == null) return;
      final restore = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tiếp tục bản nháp?'),
          content: const Text(
            'Có ảnh hoặc ghi chú chưa gửi của đơn này trên thiết bị.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Bỏ bản nháp'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tiếp tục'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (restore == true) {
        setState(() {
          _anh = nhap.anh;
          _ghiChu.text = nhap.ghiChu;
          _lyDoId = _lyDo != null && !_lyDo!.any((x) => x.id == nhap.lyDo)
              ? null
              : nhap.lyDo;
          _canKiemTra = true;
        });
        // Bản nháp có thể cũ: phải đối chiếu đơn trước khi gửi.
        _loi =
            'Đã khôi phục bản nháp. Hãy kiểm tra trạng thái đơn trước khi gửi.';
      } else if (restore == null) {
        _canThoat = true;
        Navigator.pop(context);
      } else {
        await BanNhapService.xoa(_chuNhap, widget.don.id, widget.thanhCong);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _loiNhap = 'Chưa đọc được bản nháp. Kiểm tra lại ảnh và ghi chú trước khi gửi.',
        );
      }
    } finally {
      if (mounted) setState(() => _dangKhoiPhuc = false);
    }
  }

  Future<void> _xinThoat() async {
    if (_dangXuLy) return;
    final choice = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rời màn hình đang soạn?'),
        content: const Text(
          'Lưu bản nháp để tiếp tục sau. Ảnh và ghi chú chưa được gửi lên máy chủ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 0),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 2),
            child: const Text('Bỏ và thoát'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 1),
            child: const Text('Lưu và thoát'),
          ),
        ],
      ),
    );
    if (choice == null || choice == 0 || !mounted) return;
    if (choice == 2) {
      _henLuu?.cancel();
      try {
        await BanNhapService.xoa(_chuNhap, widget.don.id, widget.thanhCong);
      } catch (_) {
        if (mounted) {
          setState(() => _loiNhap = 'Chưa xóa được bản nháp. Hãy thử lại.');
        }
        return;
      }
    } else if (!await _luuNhap()) {
      return;
    }
    if (!mounted) return;
    setState(() => _canThoat = true);
    Navigator.pop(context);
  }

  Future<void> _kiemTra() async {
    if (_dangXuLy) return;
    setState(() => _dangXuLy = true);
    try {
      final don = await ApiService.layChiTietDon(widget.don.id);
      if (!mounted) return;
      if ([
        'THANH_CONG',
        'THAT_BAI',
        'DA_HUY',
        'DA_HOAN_TRA',
      ].contains(don.trangThai)) {
        _canThoat = true;
        _henLuu?.cancel();
        try {
          await BanNhapService.xoa(_chuNhap, widget.don.id, widget.thanhCong);
        } catch (_) {}
        if (mounted) Navigator.pop(context, don);
      } else if (don.trangThai == 'DANG_GIAO') {
        setState(() {
          _canKiemTra = false;
          _loi = 'Máy chủ hiện vẫn ghi đang giao. Hãy đối chiếu điều phối trước khi xác nhận gửi lại.';
        });
      } else {
        setState(
          () => _loi =
              'Đơn đã thay đổi trạng thái. Hãy quay lại danh sách để kiểm tra.',
        );
      }
    } catch (e) {
      await _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  Future<void> _baoLoi(Object e) async {
    if (!mounted) return;
    if (e is PhienDangNhapHetHan) {
      await _luuNhap();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } else {
      setState(() {
        _loi = e.toString().replaceFirst('Exception: ', '');
        if (e is KetQuaChuaRo) _canKiemTra = true;
      });
      await _luuNhap();
    }
  }

  Future<void> _taiLyDo() async {
    setState(() {
      _dangTaiLyDo = true;
      _loi = null;
    });
    try {
      final ds = await ApiService.layLyDoThatBai();
      if (mounted) {
        setState(() {
          _lyDo = ds;
          if (!ds.any((x) => x.id == _lyDoId)) _lyDoId = null;
        });
      }
    } catch (e) {
      await _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangTaiLyDo = false);
    }
  }

  Future<void> _chupAnh() async {
    if (_dangXuLy) return;
    setState(() {
      _dangXuLy = true;
      _loi = null;
    });
    try {
      final file =
          await (widget.chupAnh?.call() ??
              ImagePicker().pickImage(
                source: ImageSource.camera,
                imageQuality: 70,
                maxWidth: 1600,
                requestFullMetadata: false,
              ));
      if (file == null) return;
      if (await file.length() > ApiService.gioiHanAnh) {
        throw Exception('Ảnh vượt quá 5 MB. Bạn hãy chụp lại.');
      }
      final bytes = await file.readAsBytes();
      ApiService.dinhDangAnh(bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        setState(() {
          _doiAnh++;
          _anh = bytes;
          _anhUrl = null;
        });
        await _luuNhap();
      }
    } on PlatformException {
      await _baoLoi(
        Exception(
          'Chưa mở được camera. Bạn hãy kiểm tra quyền camera trong cài đặt ứng dụng rồi thử lại.',
        ),
      );
    } catch (e) {
      await _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  Future<void> _xoaAnh() async {
    if (_dangXuLy || _anh == null) return;
    final dongY = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa ảnh đang soạn?'),
        content: const Text(
          'Ảnh này sẽ được bỏ khỏi form. Bạn có thể bấm Hoàn tác để khôi phục.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa ảnh'),
          ),
        ],
      ),
    );
    if (dongY != true || !mounted || _dangXuLy) return;
    final anhCu = _anh;
    final urlCu = _anhUrl;
    final lanXoa = ++_doiAnh;
    setState(() {
      _anh = null;
      _anhUrl = null;
    });
    await _luuNhap();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Đã xóa ảnh khỏi form.'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () {
            if (!mounted || _dangXuLy || _doiAnh != lanXoa || _anh != null) {
              return;
            }
            setState(() {
              _doiAnh++;
              _anh = anhCu;
              _anhUrl = urlCu;
            });
            unawaited(_luuNhap());
          },
        ),
      ),
    );
  }

  Future<void> _gui() async {
    if (_dangXuLy || _dangTaiLyDo || _dangKhoiPhuc) return;
    if (_canKiemTra) {
      await _kiemTra();
      return;
    }
    if (_anh == null) {
      setState(() => _loi = 'Bạn hãy chụp ảnh bằng chứng trước khi xác nhận.');
      return;
    }
    if (!widget.thanhCong && _lyDoId == null) {
      setState(() => _loi = 'Bạn hãy chọn lý do giao thất bại.');
      return;
    }
    if (_ghiChu.text.length > 500) {
      setState(() => _loi = 'Ghi chú tối đa 500 ký tự.');
      return;
    }
    setState(() {
      _dangXuLy = true;
      _loi = null;
    });
    try {
      final dongY = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Xác nhận kết quả giao hàng'),
          content: Text(
            'Xác nhận đơn ${widget.don.maDon} ${widget.thanhCong ? 'giao thành công' : 'giao thất bại'}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      );
      if (dongY != true || !mounted) return;
      // Giu URL neu PATCH loi de thu lai khong upload trung anh.
      _anhUrl ??= await ApiService.taiAnhBangChung(_anh!);
      if (!mounted) return;
      final donMoi = await ApiService.ketThucGiaoHang(
        widget.don.id,
        thanhCong: widget.thanhCong,
        anhUrl: _anhUrl!,
        lyDoId: _lyDoId,
        ghiChu: _ghiChu.text,
      );
      _canThoat = true;
      _henLuu?.cancel();
      try {
        await BanNhapService.xoa(_chuNhap, widget.don.id, widget.thanhCong);
      } catch (_) {}
      if (mounted) Navigator.pop(context, donMoi);
    } catch (e) {
      await _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ketQua = widget.thanhCong ? 'Giao thành công' : 'Giao thất bại';
    return PopScope(
      canPop: _canThoat || (!_dangXuLy && !_coNhap),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_xinThoat());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(ketQua)),
        bottomNavigationBar: SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFD3DDE8))),
            ),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_loiNhap != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _loiNhap!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB54708),
                      ),
                    ),
                  ),
                if (_canKiemTra)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Chưa gửi lại kết quả. Kiểm tra máy chủ trước.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                if (_loi != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _loi!,
                      style: const TextStyle(
                        color: Color(0xFFB42318),
                        height: 1.4,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: _dangXuLy || _dangTaiLyDo || _dangKhoiPhuc
                      ? null
                      : _gui,
                  child: Text(
                    _dangXuLy
                        ? 'Đang xử lý…'
                        : _canKiemTra
                        ? 'Kiểm tra kết quả trên máy chủ'
                        : widget.thanhCong
                        ? 'Xác nhận giao thành công'
                        : 'Xác nhận giao thất bại',
                  ),
                ),
              ],
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InfoBand(
              title: 'Đơn ${widget.don.maDon}',
              subtitle: widget.thanhCong
                  ? 'Lưu bằng chứng giao thành công'
                  : 'Ghi nhận giao thất bại và lý do',
              icon: widget.thanhCong
                  ? Icons.check_circle_outline
                  : Icons.error_outline,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegionTitle(
                      'Ảnh bằng chứng · Bắt buộc',
                      icon: Icons.camera_alt_outlined,
                      tint: Color(0xFF294B73),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Chụp rõ kiện hàng và nơi giao.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF667085)),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 180,
                        color: const Color(0xFFE4EBF4),
                        child: _anh != null
                            ? Image.memory(
                                _anh!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, e, stack) => const Center(
                                  child: Text(
                                    'Không xem được ảnh. Bạn hãy chụp lại.',
                                  ),
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    size: 36,
                                    color: Color(0xFF98A2B3),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Chưa có ảnh',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF667085),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _dangXuLy ? null : _chupAnh,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(
                        _anh == null ? 'Chụp ảnh bằng chứng' : 'Chụp lại ảnh',
                      ),
                    ),
                    if (_anh != null)
                      TextButton.icon(
                        onPressed: _dangXuLy ? null : _xoaAnh,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Xóa ảnh'),
                      ),
                  ],
                ),
              ),
            ),
            if (!widget.thanhCong)
              Card(
                color: const Color(0xFFFFEFE9),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const RegionTitle(
                        'Lý do · Bắt buộc',
                        icon: Icons.error_outline,
                        tint: Color(0xFFB42318),
                      ),
                      const SizedBox(height: 16),
                      if (_dangTaiLyDo)
                        const LinearProgressIndicator()
                      else if (_lyDo == null || _lyDo!.isEmpty) ...[
                        const Text(
                          'Chưa có danh sách lý do. Bạn hãy tải lại hoặc báo nhóm kiểm tra.',
                        ),
                        TextButton(
                          onPressed: _dangXuLy ? null : _taiLyDo,
                          child: const Text('Tải lại lý do'),
                        ),
                      ] else
                        DropdownButtonFormField<int>(
                          itemHeight: null,
                          initialValue:
                              _lyDo?.any((x) => x.id == _lyDoId) == true
                              ? _lyDoId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Lý do giao thất bại',
                          ),
                          items: _lyDo!
                              .map(
                                (ld) => DropdownMenuItem(
                                  value: ld.id,
                                  child: Text(ld.moTaHienThi),
                                ),
                              )
                              .toList(),
                          onChanged: _dangXuLy
                              ? null
                              : (value) {
                                  setState(() => _lyDoId = value);
                                  _henLuuNhap();
                                },
                        ),
                    ],
                  ),
                ),
              ),
            Card(
              color: const Color(0xFFE6EDF7),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegionTitle(
                      'Ghi chú thêm',
                      icon: Icons.edit_note_outlined,
                      tint: Color(0xFF294B73),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _ghiChu,
                      enabled: !_dangXuLy,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú (nếu có)',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
