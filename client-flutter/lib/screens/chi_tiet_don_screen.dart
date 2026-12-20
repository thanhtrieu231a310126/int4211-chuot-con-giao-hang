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

class _ChiTietDonScreenState extends State<ChiTietDonScreen> {
  late DonHang don;
  bool _dangCapNhat = false;

  @override
  void initState() {
    super.initState();
    don = widget.don;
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
    if (_dangCapNhat || buocTiep == null) return;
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
        appBar: AppBar(title: const Text('Chi tiết đơn')),
        bottomNavigationBar: don.trangThai == 'DANG_GIAO'
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: () => _ketThuc(true),
                        child: const Text('Giao thành công'),
                      ),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                        ),
                        onPressed: () => _ketThuc(false),
                        child: const Text('Giao thất bại'),
                      ),
                    ],
                  ),
                ),
              )
            : _buocTiep == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _dangCapNhat ? null : _capNhat,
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
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              _hienThi(don.maDon),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                label: Text(tenTrangThai),
                backgroundColor: don.trangThai == 'THAT_BAI'
                    ? Colors.red.shade100
                    : don.trangThai == 'THANH_CONG'
                    ? Colors.green.shade100
                    : Colors.orange.shade100,
              ),
            ),
            OutlinedButton.icon(
              onPressed: don.id <= 0
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LichSuGiaoScreen(don: don),
                      ),
                    ),
              icon: const Icon(Icons.history),
              label: const Text('Xem lịch sử giao hàng'),
            ),
            const Divider(height: 28),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _thongTin('Người nhận', _hienThi(don.tenNguoiNhan)),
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
                        icon: const Icon(Icons.call_outlined),
                        label: Text(don.sdtNhan),
                      )
                    else
                      _thongTin('Số điện thoại', _hienThi(don.sdtNhan)),
                    _thongTin('Địa chỉ giao hàng', _hienThi(don.diaChiHienThi)),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BanDoDonScreen(don: don),
                        ),
                      ),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Xem bản đồ giao hàng'),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _thongTin(
                      'Tiền thu hộ (COD)',
                      '${_dinhDangTien(don.tienCod)} đ',
                    ),
                    _thongTin('Trọng lượng', '${don.trongLuong} kg'),
                    _thongTin('Hạn giao', _hanGiao()),
                    _thongTin(
                      'Ghi chú giao hàng',
                      don.ghiChu.trim().isEmpty
                          ? 'Không có ghi chú giao hàng'
                          : don.ghiChu,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
