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

  bool get _coDiaChi => widget.don.diaChi.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_coDiaChi && widget.dichVu.hoTroTimViTri) {
      _viTri = widget.dichVu.timViTri(widget.don.diaChi);
    }
  }

  Future<void> _chiDuong() async {
    if (_dangMo || !_coDiaChi) return;
    setState(() => _dangMo = true);
    try {
      final daMo = await widget.dichVu.moChiDuong(widget.don.diaChi);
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
            BanDoOsm(
              key: ValueKey(viTri),
              viTri: viTri,
              taoNguonNen: widget.dichVu.taoNguonNen,
              dichVu: widget.dichVu,
            ),
            const SizedBox(height: 12),
            const Text(
              'Vị trí gợi ý từ địa chỉ. Bạn hãy kiểm tra điểm giao trước khi đi.',
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bản đồ giao hàng')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Đơn ${widget.don.maDon}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          SelectableText(
            _coDiaChi ? widget.don.diaChi : 'Chưa có địa chỉ giao hàng',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _coDiaChi && !_dangMo ? _chiDuong : null,
            icon: const Icon(Icons.directions),
            label: Text(_dangMo ? 'Đang mở…' : 'Chỉ đường bằng Google Maps'),
          ),
          const SizedBox(height: 12),
          _banDo(),
        ],
      ),
    ),
  );
}
