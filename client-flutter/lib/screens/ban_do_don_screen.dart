import '../widgets/phan_vung.dart';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../models/don_hang.dart';
import '../services/ban_do_service.dart';
import '../widgets/ban_do_osm.dart';

class BanDoDonScreen extends StatefulWidget {
  final DonHang don;
  final BanDoService dichVu;

  const BanDoDonScreen({
    super.key,
    required this.don,
    this.dichVu = const BanDoService(),
  });

  @override
  State<BanDoDonScreen> createState() => _BanDoDonScreenState();
}

class _BanDoDonScreenState extends State<BanDoDonScreen> {
  Future<LatLng?>? _viTri;
  bool _dangMo = false;
  bool _dangXacNhan = false;
  final _diaChiController = TextEditingController();

  bool get _coDiaChi => widget.don.diaChi.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_coDiaChi && widget.dichVu.hoTroTimViTri) {
      _viTri = widget.dichVu.timViTri(widget.don.diaChi);
    }
  }

  @override
  void dispose() {
    _diaChiController.dispose();
    super.dispose();
  }

  Future<void> _chiDuong() async {
    if (_dangMo || _dangXacNhan || !_coDiaChi) return;
    _dangXacNhan = true;
    final controller = _diaChiController;
    controller.text = BanDoService.diaChiTimKiem(widget.don.diaChiHienThi);
    final query = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        title: Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Mở địa điểm',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ĐỊA CHỈ ĐƠN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF667085),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.don.diaChiHienThi,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Color(0xFF344054),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                minLines: 1,
                maxLines: 2,
                style: const TextStyle(fontSize: 15, height: 1.4),
                decoration: InputDecoration(
                  labelText: 'Địa chỉ tìm kiếm',
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.all(14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFD0D5DD)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  controller.text =
                      '${widget.don.diaChiHienThi.split(',').first}, Hồ Chí Minh, Vietnam';
                },
                icon: const Icon(Icons.manage_search, size: 18),
                label: const Text('Thử tìm theo số nhà và đường (TP.HCM)'),
              ),
              const SizedBox(height: 10),
              const Text(
                'Giữ khu vực để tránh trùng tên đường. Nếu tìm rút gọn, hãy đối chiếu kỹ kết quả.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Color(0xFF667085),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Mở Google Maps'),
          ),
        ],
      ),
    );
    _dangXacNhan = false;
    if (!mounted || query == null) return;
    setState(() => _dangMo = true);
    try {
      final daMo = await widget.dichVu.moChiDuong(query);
      if (!daMo) throw StateError('Không mở được Google Maps');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa mở được Google Maps. Bạn hãy thử lại hoặc sao chép địa chỉ để tìm đường.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _dangMo = false);
    }
  }

  Widget _thongBao(String noiDung, {bool thuLai = false}) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.map_outlined, size: 40),
          const SizedBox(height: 12),
          Text(noiDung, textAlign: TextAlign.center),
          if (thuLai)
            TextButton(
              onPressed: () => setState(() {
                _viTri = widget.dichVu.timViTri(widget.don.diaChi);
              }),
              child: const Text('Tìm lại vị trí'),
            ),
        ],
      ),
    ),
  );

  Widget _banDo() {
    if (!_coDiaChi) {
      return _thongBao(
        'Đơn chưa có địa chỉ giao hàng. Bạn hãy liên hệ người điều phối để bổ sung.',
      );
    }
    if (!widget.dichVu.hoTroTimViTri) {
      return _thongBao(
        'Thiết bị này chưa hỗ trợ tìm vị trí trong ứng dụng. Bạn vẫn có thể mở Google Maps để xem đường đi.',
      );
    }
    return FutureBuilder<LatLng?>(
      future: _viTri,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 200,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Đang tìm vị trí giao hàng…'),
                ],
              ),
            ),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _thongBao(
            'Chưa tìm được vị trí từ địa chỉ này. Bạn có thể thử lại hoặc mở Google Maps để tìm đường.',
            thuLai: true,
          );
        }
        final viTri = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BanDoOsm(key: ValueKey(viTri), viTri: viTri, dichVu: widget.dichVu),
            const SizedBox(height: 12),
            const Text(
              'Vị trí gần đúng, cần đối chiếu số nhà với người nhận.',
              style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bản đồ giao hàng')),
    bottomNavigationBar: SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFD3DDE8))),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: FilledButton.icon(
          onPressed: _coDiaChi && !_dangMo ? _chiDuong : null,
          icon: const Icon(Icons.near_me_outlined, size: 18),
          label: Text(_dangMo ? 'Đang mở…' : 'Tìm địa chỉ trên Google Maps'),
        ),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoBand(
            title: 'Đơn ${widget.don.maDon}',
            subtitle: _coDiaChi
                ? widget.don.diaChiHienThi
                : 'Chưa có địa chỉ giao hàng',
            icon: Icons.location_on_outlined,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(padding: const EdgeInsets.all(12), child: _banDo()),
          ),
          const SizedBox(height: 12),
          const Text(
            'Đối chiếu địa chỉ trong Google Maps trước khi chọn Chỉ đường.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF667085),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}
