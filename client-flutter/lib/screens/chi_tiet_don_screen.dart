import '../widgets/phan_vung.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';

import '../models/don_hang.dart';
import '../services/api_service.dart';
import 'ket_qua_giao_screen.dart';
import 'ban_do_don_screen.dart';
import 'lich_su_giao_screen.dart';

class ChiTietDonScreen extends StatefulWidget {
  final DonHang don;
  final String tenTrangThai;

  const ChiTietDonScreen({
    super.key,
    required this.don,
    required this.tenTrangThai,
  });

  @override
  State<ChiTietDonScreen> createState() => _ChiTietDonScreenState();
}

class _ChiTietDonScreenState extends State<ChiTietDonScreen>
    with WidgetsBindingObserver {
  late DonHang don;
  bool _dangCapNhat = false;
  bool _dangDongBo = false;
  String? _loiDongBo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    don = widget.don;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _dongBo();
    }
  }

  Future<void> _dongBo() async {
    if (_dangDongBo || _dangCapNhat || don.id <= 0) return;
    setState(() => _dangDongBo = true);
    try {
      final moi = await ApiService.layChiTietDon(don.id);
      if (!mounted) return;
      setState(() {
        don = moi;
        _loiDongBo = null;
      });
    } on PhienDangNhapHetHan {
      if (mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _loiDongBo =
              'Chưa xác nhận được đơn mới nhất. Tải lại trước khi cập nhật.',
        );
      }
    } finally {
      if (mounted) setState(() => _dangDongBo = false);
    }
  }

  Future<void> _moBanDo() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BanDoDonScreen(don: don)));
    if (mounted) await _dongBo();
  }

  String get tenTrangThai => switch (don.trangThai) {
    'DA_LAY_HANG' => 'Đã lấy hàng',
    'DANG_GIAO' => 'Đang giao',
    'THANH_CONG' => 'Giao thành công',
    'THAT_BAI' => 'Giao thất bại',
    _ => widget.tenTrangThai,
  };

  String? get _buocTiep => switch (don.trangThai) {
    'DA_GAN' => 'DA_LAY_HANG',
    'DA_LAY_HANG' => 'DANG_GIAO',
    _ => null,
  };

  Future<void> _ketThuc(bool thanhCong) async {
    if (_dangDongBo || _loiDongBo != null) return;
    final donMoi = await Navigator.of(context).push<DonHang>(
      MaterialPageRoute(
        builder: (_) => KetQuaGiaoScreen(don: don, thanhCong: thanhCong),
      ),
    );
    if (!mounted || donMoi == null) return;
    setState(() => don = donMoi);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Đã xác nhận: $tenTrangThai')));
  }

  Future<void> _capNhat() async {
    final buocTiep = _buocTiep;
    if (_dangCapNhat || _dangDongBo || _loiDongBo != null || buocTiep == null) {
      return;
    }
    setState(() => _dangCapNhat = true);
    try {
      final dongY = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            buocTiep == 'DA_LAY_HANG'
                ? 'Xác nhận đã lấy hàng'
                : 'Xác nhận bắt đầu giao',
          ),
          content: Text(
            buocTiep == 'DA_LAY_HANG'
                ? 'Bạn đã nhận hàng của đơn ${don.maDon}?'
                : 'Bạn bắt đầu giao đơn ${don.maDon}?',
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
      final donMoi = await ApiService.capNhatTienTrinh(don.id, buocTiep);
      if (!mounted) return;
      setState(() => don = donMoi);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã cập nhật đơn ${don.maDon}: $tenTrangThai')),
      );
    } on PhienDangNhapHetHan {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(PhienDangNhapHetHan().toString())));
    } catch (e) {
      if (!mounted) return;
      if (e is KetQuaChuaRo) {
        setState(
          () => _loiDongBo = 'Kết quả cập nhật chưa rõ. Hãy tải lại đơn trước khi thao tác tiếp.',
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _dangCapNhat = false);
    }
  }

  String _hienThi(String giaTri) =>
      giaTri.trim().isEmpty ? 'Chưa có thông tin' : giaTri;

  String _dinhDangTien(int tien) => tien.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );

  String _hanGiao() {
    final han = don.hanGiao;
    if (han == null) return 'Chưa có thông tin';
    // Hien thi gio Viet Nam, khong phu thuoc mui gio may dang chay.
    final gioVN = han.toUtc().add(const Duration(hours: 7));
    String haiSo(int so) => so.toString().padLeft(2, '0');
    return '${haiSo(gioVN.day)}/${haiSo(gioVN.month)}/${gioVN.year} '
        '${haiSo(gioVN.hour)}:${haiSo(gioVN.minute)} (giờ Việt Nam)';
  }

  Widget _thongTin(String nhan, String giaTri) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(nhan, style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 4),
        SelectableText(giaTri, style: const TextStyle(fontSize: 16)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dangCapNhat,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết đơn'),
          actions: [
            IconButton(
              onPressed: _dangDongBo ? null : _dongBo,
              tooltip: 'Tải lại đơn',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        bottomNavigationBar: don.trangThai == 'DANG_GIAO'
            ? SafeArea(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFD3DDE8))),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: _dangDongBo || _loiDongBo != null
                            ? null
                            : () => _ketThuc(true),
                        child: const Text('Giao thành công'),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                        ),
                        onPressed: _dangDongBo || _loiDongBo != null
                            ? null
                            : () => _ketThuc(false),
                        child: const Text('Giao thất bại'),
                      ),
                    ],
                  ),
                ),
              )
            : _buocTiep == null
            ? null
            : SafeArea(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFD3DDE8))),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _dangCapNhat || _dangDongBo || _loiDongBo != null
                        ? null
                        : _capNhat,
                    child: Text(
                      _dangCapNhat
                          ? 'Đang xử lý…'
                          : _buocTiep == 'DA_LAY_HANG'
                          ? 'Đã lấy hàng'
                          : 'Bắt đầu giao',
                    ),
                  ),
                ),
              ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_dangDongBo) const LinearProgressIndicator(),
            if (_loiDongBo != null)
              Card(
                color: const Color(0xFFFFF3E8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_loiDongBo!),
                ),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _hienThi(don.maDon),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF667085),
                  ),
                ),
                Chip(
                  label: Text(tenTrangThai),
                  side: BorderSide.none,
                  backgroundColor: don.trangThai == 'THAT_BAI'
                      ? const Color(0xFFFEF3F2)
                      : don.trangThai == 'THANH_CONG'
                      ? const Color(0xFFECFDF3)
                      : const Color(0xFFFFF3E8),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              color: const Color(0xFFE6EDF7),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegionTitle(
                      'ĐỊA CHỈ GIAO HÀNG',
                      icon: Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _hienThi(don.diaChiHienThi),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D2939),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _hienThi(don.tenNguoiNhan),
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF475467),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (don.sdtNhan.trim().isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            final ok = await launchUrl(
                              Uri(scheme: 'tel', path: don.sdtNhan.trim()),
                              mode: LaunchMode.externalApplication,
                            );
                            if (!ok) throw StateError('phone');
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Chưa mở được ứng dụng gọi điện.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.call_outlined, size: 18),
                        label: Text(don.sdtNhan),
                      )
                    else
                      _thongTin('Số điện thoại', _hienThi(don.sdtNhan)),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _moBanDo,
                      icon: const Icon(Icons.near_me_outlined, size: 18),
                      label: const Text('Xem bản đồ giao hàng'),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              color: const Color(0xFFFFEAD8),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const RegionTitle(
                      'Tiền thu hộ (COD)',
                      icon: Icons.payments_outlined,
                      tint: Color(0xFF93370D),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      '${_dinhDangTien(don.tienCod)} đ',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF7A2E0E),
                      ),
                    ),
                    const Divider(height: 24, color: Color(0xFFFED7AA)),
                    _thongTin('Hạn giao', _hanGiao()),
                    _thongTin('Trọng lượng', '${don.trongLuong} kg'),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const RegionTitle(
                      'Ghi chú giao hàng',
                      icon: Icons.edit_note_outlined,
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      don.ghiChu.trim().isEmpty
                          ? 'Không có ghi chú giao hàng'
                          : don.ghiChu,
                      style: const TextStyle(fontSize: 15, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: don.id <= 0
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LichSuGiaoScreen(don: don),
                      ),
                    ),
              icon: const Icon(Icons.history, size: 18),
              label: const Text('Xem lịch sử giao hàng'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
