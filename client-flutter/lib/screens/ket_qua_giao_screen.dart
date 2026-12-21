import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/don_hang.dart';
import '../services/api_service.dart';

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

class _KetQuaGiaoScreenState extends State<KetQuaGiaoScreen> {
  final _ghiChu = TextEditingController();
  Uint8List? _anh;
  String? _anhUrl;
  int _doiAnh = 0;
  List<LyDoThatBai>? _lyDo;
  int? _lyDoId;
  bool _dangXuLy = false;
  bool _dangTaiLyDo = false;
  String? _loi;

  @override
  void initState() {
    super.initState();
    if (!widget.thanhCong) _taiLyDo();
  }

  @override
  void dispose() {
    _ghiChu.dispose();
    super.dispose();
  }

  void _baoLoi(Object e) {
    if (!mounted) return;
    if (e is PhienDangNhapHetHan) {
      Navigator.of(context).pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } else {
      setState(() => _loi = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _taiLyDo() async {
    setState(() {
      _dangTaiLyDo = true;
      _loi = null;
    });
    try {
      final ds = await ApiService.layLyDoThatBai();
      if (mounted) setState(() => _lyDo = ds);
    } catch (e) {
      _baoLoi(e);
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
      }
    } on PlatformException {
      _baoLoi(
        Exception(
          'Chưa mở được camera. Bạn hãy kiểm tra quyền camera trong cài đặt ứng dụng rồi thử lại.',
        ),
      );
    } catch (e) {
      _baoLoi(e);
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
          },
        ),
      ),
    );
  }

  Future<void> _gui() async {
    if (_dangXuLy || _dangTaiLyDo) return;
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
      if (mounted) Navigator.pop(context, donMoi);
    } catch (e) {
      _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ketQua = widget.thanhCong ? 'Giao thành công' : 'Giao thất bại';
    return PopScope(
      canPop: !_dangXuLy,
      child: Scaffold(
        appBar: AppBar(title: Text(ketQua)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Đơn ${widget.don.maDon}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            const Text('Chụp ảnh bằng chứng để lưu cùng kết quả giao hàng.'),
            const SizedBox(height: 8),
            if (_anh != null)
              Image.memory(
                _anh!,
                height: 180,
                fit: BoxFit.contain,
                errorBuilder: (_, e, stack) =>
                    const Text('Không xem được ảnh. Bạn hãy chụp lại.'),
              ),
            OutlinedButton.icon(
              onPressed: _dangXuLy ? null : _chupAnh,
              icon: const Icon(Icons.camera_alt),
              label: Text(
                _anh == null ? 'Chụp ảnh bằng chứng' : 'Chụp lại ảnh',
              ),
            ),
            if (_anh != null)
              TextButton.icon(
                onPressed: _dangXuLy ? null : _xoaAnh,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Xóa ảnh'),
              ),
            if (!widget.thanhCong) ...[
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
                  initialValue: _lyDoId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lý do giao thất bại',
                  ),
                  items: _lyDo!
                      .map(
                        (ld) => DropdownMenuItem(
                          value: ld.id,
                          child: Text(ld.moTa, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: _dangXuLy
                      ? null
                      : (value) => setState(() => _lyDoId = value),
                ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _ghiChu,
              enabled: !_dangXuLy,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Ghi chú (nếu có)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_loi != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _loi!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _dangXuLy || _dangTaiLyDo ? null : _gui,
              child: Text(
                _dangXuLy
                    ? 'Đang xử lý…'
                    : widget.thanhCong
                    ? 'Xác nhận giao thành công'
                    : 'Xác nhận giao thất bại',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
