import 'package:flutter/material.dart';

import '../services/api_service.dart';

class NhanDonPanel extends StatefulWidget {
  final int lanTai;
  final VoidCallback onHetPhien;

  const NhanDonPanel({
    super.key,
    required this.lanTai,
    required this.onHetPhien,
  });

  @override
  State<NhanDonPanel> createState() => _NhanDonPanelState();
}

class _NhanDonPanelState extends State<NhanDonPanel> {
  bool? _nhanDon;
  bool _dangTai = false;
  bool _dangGui = false;
  String? _loi;

  @override
  void initState() {
    super.initState();
    _taiLai();
  }

  @override
  void didUpdateWidget(covariant NhanDonPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lanTai != widget.lanTai) _taiLai();
  }

  void _baoLoi(Object e) {
    if (!mounted) return;
    if (e is PhienDangNhapHetHan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onHetPhien();
      });
    } else {
      setState(() => _loi = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _taiLai() async {
    if (_dangTai || _dangGui) return;
    setState(() {
      _dangTai = true;
      _loi = null;
    });
    try {
      final nhanDon = await ApiService.layTrangThaiNhanDon();
      if (mounted) setState(() => _nhanDon = nhanDon);
    } catch (e) {
      _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangTai = false);
    }
  }

  Future<void> _doi(bool nhanDon) async {
    if (_dangTai || _dangGui || _loi != null) return;
    setState(() {
      _dangGui = true;
      _loi = null;
    });
    try {
      final daNhan = await ApiService.doiTrangThaiNhanDon(nhanDon);
      if (!mounted) return;
      setState(() => _nhanDon = daNhan);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            daNhan
                ? 'Đã bật nhận đơn mới.'
                : 'Đã tắt nhận đơn mới. Các đơn đang cầm vẫn giao bình thường.',
          ),
        ),
      );
    } catch (e) {
      _baoLoi(e);
    } finally {
      if (mounted) setState(() => _dangGui = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    elevation: 0,
    color: _loi != null
        ? const Color(0xFFFFF3E8)
        : _nhanDon == true
        ? const Color(0xFFE6F3ED)
        : const Color(0xFFE8EDF3),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: _nhanDon == true
            ? const Color(0xFFB8D8C8)
            : const Color(0xFFCCD5E0),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_nhanDon != null)
          SwitchListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            secondary: const Icon(
              Icons.local_shipping_outlined,
              color: Color(0xFFE66300),
              size: 24,
            ),
            title: const Text(
              'Nhận đơn mới',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1D2939),
              ),
            ),
            subtitle: Text(
              _dangGui
                  ? 'Đang chờ xác nhận…'
                  : _nhanDon!
                  ? 'Sẵn sàng nhận đơn mới'
                  : 'Đang tắt nhận đơn mới',
              style: const TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
            value: _nhanDon!,
            onChanged: _dangTai || _dangGui || _loi != null ? null : _doi,
          )
        else
          const ListTile(
            title: Text('Nhận đơn mới'),
            subtitle: Text('Chưa xác định được trạng thái'),
          ),
        if (_dangTai)
          const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          ),
        if (_loi != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _loi!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_loi != null)
          TextButton(
            onPressed: _dangTai || _dangGui ? null : _taiLai,
            child: const Text('Tải lại trạng thái'),
          ),
        if (_nhanDon == false && !_dangGui && _loi == null)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text('Các đơn đang cầm vẫn giao bình thường.'),
          ),
      ],
    ),
  );
}
