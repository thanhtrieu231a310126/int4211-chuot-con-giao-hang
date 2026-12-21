import 'package:flutter/material.dart';

import '../models/don_hang.dart';
import '../models/cod.dart';
import '../services/api_service.dart';
import '../widgets/nhan_don_panel.dart';
import 'chi_tiet_don_screen.dart';
import 'cod_screen.dart';

class DsDonScreen extends StatefulWidget {
  const DsDonScreen({super.key});

  @override
  State<DsDonScreen> createState() => _DsDonScreenState();
}

class _DsDonScreenState extends State<DsDonScreen> {
  late Future<List<DonHang>> _tuongLaiDs;
  int _lanTai = 0;
  bool _dangVeDangNhap = false;

  @override
  void initState() {
    super.initState();
    _tuongLaiDs = _layDon();
  }

  Future<void> _veDangNhap({bool hetHan = false}) async {
    if (!mounted || _dangVeDangNhap) return;
    _dangVeDangNhap = true;
    try {
      await ApiService.dangXuat();
    } catch (e) {
      if (!mounted) return;
      _dangVeDangNhap = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
    if (hetHan) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(PhienDangNhapHetHan().toString())));
    }
  }

  Future<List<DonHang>> _layDon() async {
    try {
      return await ApiService.layDonCuaToi();
    } on PhienDangNhapHetHan {
      // Cho frame hien tai hoan tat truoc khi doi man hinh.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _veDangNhap(hetHan: true);
      });
      return [];
    }
  }

  Future<void> _xacNhanDangXuat() async {
    final dongY = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn muốn đăng xuất khỏi tài khoản này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (dongY == true && mounted) _veDangNhap();
  }

  Future<void> _taiLai() async {
    setState(() {
      _tuongLaiDs = _layDon();
      _lanTai++;
    });
    try {
      await _tuongLaiDs;
    } catch (_) {
      // FutureBuilder hien loi va nut thu lai.
    }
  }

  (String, Color) _hienThiTrangThai(String trangThai) {
    switch (trangThai) {
      case 'CHUA_GAN':
        return ('Chưa gán', Colors.grey);
      case 'DA_GAN':
        return ('Đã gán', Colors.blue);
      case 'DA_LAY_HANG':
        return ('Đã lấy hàng', Colors.indigo);
      case 'DANG_GIAO':
        return ('Đang giao', Colors.orange);
      case 'THANH_CONG':
        return ('Thành công', Colors.green);
      case 'THAT_BAI':
        return ('Thất bại', Colors.red);
      case 'CHO_GIAO_LAI':
        return ('Chờ giao lại', Colors.purple);
      case 'DA_HOAN_TRA':
        return ('Đã hoàn trả', Colors.brown);
      case 'DA_HUY':
        return ('Đã hủy', Colors.black54);
      default:
        return (trangThai, Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Chuột Con Giao Hàng',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Danh sách đơn'),
                selected: true,
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Tiền thu hộ (COD)'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const CodScreen()));
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Đăng xuất tài khoản'),
                onTap: () {
                  Navigator.pop(context);
                  _xacNhanDangXuat();
                },
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: const Text('Đơn của tôi'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const CodScreen())),
            icon: const Icon(Icons.payments_outlined),
            label: const Text('COD'),
          ),
          IconButton(
            onPressed: _xacNhanDangXuat,
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          NhanDonPanel(
            lanTai: _lanTai,
            onHetPhien: () => _veDangNhap(hetHan: true),
          ),
          Expanded(
            child: FutureBuilder<List<DonHang>>(
              future: _tuongLaiDs,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          snapshot.error.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _taiLai,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  );
                }
                final danhSach = snapshot.data ?? [];
                return RefreshIndicator(
                  onRefresh: _taiLai,
                  child: danhSach.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 200),
                            Center(
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 64,
                                color: Colors.orange,
                              ),
                            ),
                            SizedBox(height: 16),
                            Center(child: Text('Chưa có đơn nào được giao')),
                            Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'Kéo xuống để tải lại danh sách đơn',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: danhSach.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  8,
                                ),
                                child: Text(
                                  '${danhSach.length} đơn đang cầm',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              );
                            }
                            final don = danhSach[index - 1];
                            final (chu, mau) = _hienThiTrangThai(don.trangThai);
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: ListTile(
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ChiTietDonScreen(
                                        don: don,
                                        tenTrangThai: chu,
                                      ),
                                    ),
                                  );
                                  if (mounted) await _taiLai();
                                },
                                title: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      don.maDon,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      don.tenNguoiNhan,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    Text(don.diaChiHienThi),
                                    const SizedBox(height: 8),
                                    Text(
                                      don.tienCod == 0
                                          ? 'Không thu hộ · ${don.trongLuong} kg'
                                          : 'COD: ${tienCod(don.tienCod)} · ${don.trongLuong} kg',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF222222),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Chip(
                                      label: Text(
                                        chu,
                                        style: TextStyle(color: mau),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      side: BorderSide.none,
                                      backgroundColor: mau.withValues(
                                        alpha: 0.10,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                  size: 20,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
