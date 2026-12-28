import '../widgets/phan_vung.dart';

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

class _DsDonScreenState extends State<DsDonScreen> with WidgetsBindingObserver {
  late Future<List<DonHang>> _tuongLaiDs;
  int _lanTai = 0;
  String? _locTrangThai;
  bool _dangVeDangNhap = false;
  bool _dangTaiLai = false;
  bool _dongBoLoi = false;

  @override
  void initState() {
    super.initState();
    _tuongLaiDs = _layDon();
    WidgetsBinding.instance.addObserver(this);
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
      _taiLai();
    }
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

  Future<void> _taiLai({bool nen = false}) async {
    if (_dangTaiLai || !mounted) return;
    _dangTaiLai = true;
    if (nen) {
      try {
        final ds = await _layDon();
        if (mounted) {
          setState(() {
            _dongBoLoi = false;
            _tuongLaiDs = Future.value(ds);
            _lanTai++;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() => _dongBoLoi = true);
        } // Giữ danh sách cũ, báo chưa đồng bộ.
      } finally {
        _dangTaiLai = false;
      }
      return;
    }
    setState(() {
      _dongBoLoi = false;
      _tuongLaiDs = _layDon();
      _lanTai++;
    });
    try {
      await _tuongLaiDs;
    } catch (_) {
      // FutureBuilder hien loi va nut thu lai.
    } finally {
      _dangTaiLai = false;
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

  Widget _hanGiao(DonHang don) {
    final han = don.hanGiao!;
    final gio = han.toUtc().add(const Duration(hours: 7));
    String hai(int n) => n.toString().padLeft(2, '0');
    final quaHan =
        han.isBefore(ApiService.gioHienTai) &&
        [
          'DA_GAN',
          'DA_LAY_HANG',
          'DANG_GIAO',
          'CHO_GIAO_LAI',
        ].contains(don.trangThai);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.schedule_outlined,
            size: 15,
            color: quaHan ? const Color(0xFFB42318) : const Color(0xFF667085),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${quaHan ? 'Quá hạn' : 'Hạn giao'} · ${hai(gio.day)}/${hai(gio.month)}/${gio.year} · ${hai(gio.hour)}:${hai(gio.minute)} (VN)',
              style: TextStyle(
                fontSize: 12,
                color: quaHan
                    ? const Color(0xFFB42318)
                    : const Color(0xFF667085),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dauDanhSach(List<DonHang> tatCa, String? loc) {
    final states = tatCa.map((d) => d.trangThai).toSet();
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InfoBand(
              title: '${tatCa.length} đơn đang phụ trách',
              icon: Icons.inventory_2_outlined,
            ),
          ),
          if (states.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final state in <String?>[null, ...states])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          state == null
                              ? 'Tất cả (${tatCa.length})'
                              : '${_hienThiTrangThai(state).$1} (${tatCa.where((d) => d.trangThai == state).length})',
                        ),
                        selected: loc == state,
                        onSelected: (_) =>
                            setState(() => _locTrangThai = state),
                        showCheckmark: false,
                        selectedColor: const Color(0xFFFFE8D5),
                        side: BorderSide(
                          color: loc == state
                              ? const Color(0xFFE66300)
                              : const Color(0xFFE4E7EC),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          color: loc == state
                              ? const Color(0xFF93370D)
                              : const Color(0xFF667085),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _theDon(DonHang don) {
    final (chu, mau) = _hienThiTrangThai(don.trangThai);
    final color = switch (don.trangThai) {
      'DANG_GIAO' => const Color(0xFFB54708),
      'THANH_CONG' => const Color(0xFF067647),
      'THAT_BAI' => const Color(0xFFB42318),
      _ => mau,
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withValues(alpha: .35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChiTietDonScreen(don: don, tenTrangThai: chu),
            ),
          );
          if (mounted) await _taiLai();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    don.maDon,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF667085),
                      letterSpacing: 0.3,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      chu,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: Color(0xFFB54708),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      don.diaChiHienThi,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1D2939),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: Color(0xFF98A2B3),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.person_outline,
                      size: 16,
                      color: Color(0xFF98A2B3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      don.tenNguoiNhan,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ),
                ],
              ),
              if (don.hanGiao != null) _hanGiao(don),
              const Divider(height: 24, color: Color(0xFFF2F4F7)),
              Wrap(
                spacing: 20,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.payments_outlined,
                        size: 16,
                        color: Color(0xFFE66300),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          don.tienCod == 0
                              ? 'Không thu hộ'
                              : 'COD ${tienCod(don.tienCod)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF344054),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 15,
                        color: Color(0xFF98A2B3),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${don.trongLuong} kg',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            NhanDonPanel(
              lanTai: _lanTai,
              onHetPhien: () => _veDangNhap(hetHan: true),
            ),
            if (_dongBoLoi)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Chưa tải được thay đổi mới.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB54708),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _taiLai,
                      child: const Text('Tải lại'),
                    ),
                  ],
                ),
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
                  final tatCa = snapshot.data ?? [];
                  final loc = tatCa.any((d) => d.trangThai == _locTrangThai)
                      ? _locTrangThai
                      : null;
                  final danhSach = loc == null
                      ? tatCa
                      : tatCa.where((d) => d.trangThai == loc).toList();
                  return RefreshIndicator(
                    onRefresh: _taiLai,
                    child: danhSach.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 80),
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
                                  'Bật nhận đơn để điều phối gán đơn cho bạn\nKéo xuống để tải lại danh sách',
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
                                return _dauDanhSach(tatCa, loc);
                              }
                              return _theDon(danhSach[index - 1]);
                            },
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
