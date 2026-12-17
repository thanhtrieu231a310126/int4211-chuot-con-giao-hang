import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ban_do_service.dart';

class BanDoOsm extends StatefulWidget {
  final LatLng viTri;
  final TileProvider Function() taoNguonNen;
  final BanDoService dichVu;

  const BanDoOsm({
    super.key,
    required this.viTri,
    required this.taoNguonNen,
    this.dichVu = const BanDoService(),
  });

  @override
  State<BanDoOsm> createState() => _BanDoOsmState();
}

class _BanDoOsmState extends State<BanDoOsm> {
  final _dieuKhien = MapController();
  final _taiLai = StreamController<void>.broadcast();
  late final TileProvider _nguonNen = widget.taoNguonNen();
  bool _loiNen = false;
  bool _choBaoLoi = false;
  LatLng? _toi;
  double? _saiSo;
  bool _dangLay = false;
  late final Future<String> _diaChiDoiChieu;

  @override
  void initState() {
    super.initState();
    _diaChiDoiChieu = widget.dichVu.diaChiTaiDiem(widget.viTri);
  }

  Future<void> _viTriToi() async {
    if (_dangLay) return;
    setState(() => _dangLay = true);
    try {
      final p = await widget.dichVu.viTriHienTai();
      if (!mounted) return;
      if (!p.latitude.isFinite ||
          !p.longitude.isFinite ||
          p.latitude.abs() > 90 ||
          p.longitude.abs() > 180) {
        throw Exception('Thiết bị trả vị trí không hợp lệ. Bạn hãy thử lại.');
      }
      setState(() {
        _toi = LatLng(p.latitude, p.longitude);
        _saiSo = p.accuracy;
      });
      _dieuKhien.move(_toi!, 16);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is TimeoutException
                  ? 'Chưa lấy được vị trí. Bạn hãy thử lại ở nơi có tín hiệu tốt.'
                  : e.toString().replaceFirst('Exception: ', ''),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _dangLay = false);
    }
  }

  void _baoLoiNen() {
    if (_loiNen || _choBaoLoi) return;
    _choBaoLoi = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _choBaoLoi = false;
      if (mounted) setState(() => _loiNen = true);
    });
  }

  Future<void> _moNguon() async {
    try {
      if (await launchUrl(
        Uri.https('www.openstreetmap.org', '/copyright'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Thông báo chung, không đưa lỗi kỹ thuật vào giao diện.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa mở được trang nguồn bản đồ. Bạn hãy thử lại.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _taiLai.close();
    _dieuKhien.dispose();
    // TileLayer sở hữu và dispose _nguonNen.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Bản đồ OpenStreetMap'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _dangLay ? null : _viTriToi,
            icon: const Icon(Icons.my_location),
            label: Text(_dangLay ? 'Đang lấy vị trí…' : 'Vị trí của tôi'),
          ),
          OutlinedButton.icon(
            onPressed: () => _dieuKhien.move(widget.viTri, 16),
            icon: const Icon(Icons.location_on),
            label: const Text('Về điểm giao'),
          ),
        ],
      ),
      FutureBuilder<String>(
        future: _diaChiDoiChieu,
        builder: (_, s) => Text(
          s.connectionState != ConnectionState.done
              ? 'Đang đối chiếu địa chỉ điểm ghim…'
              : s.hasError
              ? 'Chưa đối chiếu được địa chỉ điểm ghim. Hãy kiểm tra với người nhận.'
              : 'Địa chỉ tìm được: ${s.data}. Hãy đối chiếu với địa chỉ đơn; chưa xác minh đúng số nhà.',
        ),
      ),
      if (_saiSo != null)
        Text(
          'Vị trí của tôi: sai số ước tính ${_saiSo!.round()} m. Bấm lại để cập nhật.',
        ),
      SizedBox(
        height: 320,
        child: FlutterMap(
          mapController: _dieuKhien,
          options: MapOptions(
            initialCenter: widget.viTri,
            initialZoom: 16,
            minZoom: 3,
            maxZoom: 19,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.chuotcon.app_client',
              tileProvider: _nguonNen,
              maxNativeZoom: 19,
              panBuffer: 0,
              keepBuffer: 1,
              reset: _taiLai.stream,
              evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
              errorTileCallback: (_, _, _) => _baoLoiNen(),
            ),
            MarkerLayer(
              markers: [
                if (_toi != null)
                  Marker(
                    point: _toi!,
                    width: 28,
                    height: 28,
                    child: const Icon(
                      Icons.my_location,
                      color: Colors.blue,
                      semanticLabel: 'Vị trí của tôi',
                    ),
                  ),
                Marker(
                  point: widget.viTri,
                  width: 48,
                  height: 48,
                  alignment: Alignment.bottomCenter,
                  child: const Icon(
                    Icons.location_pin,
                    color: Colors.red,
                    size: 48,
                    semanticLabel: 'Điểm giao gợi ý',
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Phóng to bản đồ',
                      onPressed: () => _dieuKhien.move(
                        _dieuKhien.camera.center,
                        (_dieuKhien.camera.zoom + 1).clamp(3, 19),
                      ),
                      icon: const Icon(Icons.add),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Thu nhỏ bản đồ',
                      onPressed: () => _dieuKhien.move(
                        _dieuKhien.camera.center,
                        (_dieuKhien.camera.zoom - 1).clamp(3, 19),
                      ),
                      icon: const Icon(Icons.remove),
                    ),
                  ],
                ),
              ),
            ),
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
              textStyle: const TextStyle(fontSize: 11),
              onTap: _moNguon,
            ),
          ],
        ),
      ),
      if (_loiNen) ...[
        const SizedBox(height: 8),
        const Text(
          'Một phần nền bản đồ chưa tải được. Bạn hãy kiểm tra mạng và tải lại, hoặc dùng nút chỉ đường Google Maps.',
        ),
        TextButton(
          onPressed: () {
            setState(() => _loiNen = false);
            _taiLai.add(null);
          },
          child: const Text('Tải lại bản đồ'),
        ),
      ],
    ],
  );
}
