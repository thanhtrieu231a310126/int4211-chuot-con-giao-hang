import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:url_launcher/url_launcher.dart';

import '../services/ban_do_service.dart';

class BanDoOsm extends StatefulWidget {
  final LatLng viTri;
  final BanDoService dichVu;
  final ValueChanged<ml.MapLibreMapController>? onMapReady;
  const BanDoOsm({
    super.key,
    required this.viTri,
    this.dichVu = const BanDoService(),
    this.onMapReady,
  });
  @override
  State<BanDoOsm> createState() => _BanDoOsmState();
}

class _BanDoOsmState extends State<BanDoOsm> {
  ml.MapLibreMapController? _map;
  late Future<String> _style;
  late final Future<String> _diaChi;
  Timer? _choNen;
  bool _sanSang = false;
  bool _loi = false;
  bool _dangLay = false;
  LatLng? _toi;
  double? _saiSo;
  int _lanTai = 0;
  ml.LatLng _diem(LatLng p) => ml.LatLng(p.latitude, p.longitude);

  @override
  void initState() {
    super.initState();
    _diaChi = widget.dichVu.diaChiTaiDiem(widget.viTri);
    _taiStyle();
  }

  void _taiStyle() {
    _style = rootBundle.loadString('assets/maps/vietnam-style.json');
    _choNen?.cancel();
    _choNen = Timer(const Duration(seconds: 30), () {
      if (mounted && !_sanSang) setState(() => _loi = true);
    });
  }

  Map<String, dynamic> _cacDiem() => {
    'type': 'FeatureCollection',
    'features': [
      {
        'type': 'Feature',
        'properties': {'kind': 'delivery'},
        'geometry': {
          'type': 'Point',
          'coordinates': [widget.viTri.longitude, widget.viTri.latitude],
        },
      },
      if (_toi != null)
        {
          'type': 'Feature',
          'properties': {'kind': 'me'},
          'geometry': {
            'type': 'Point',
            'coordinates': [_toi!.longitude, _toi!.latitude],
          },
        },
    ],
  };

  Future<void> _styleDaTai() async {
    final map = _map;
    if (map == null) return;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 48, 32),
        Paint()..color = const Color(0xffda251d),
      );
      final star = ui.Path();
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? 10.0 : 4.0;
        final a = -math.pi / 2 + i * math.pi / 5;
        final x = 24 + math.cos(a) * radius, y = 16 + math.sin(a) * radius;
        if (i == 0) {
          star.moveTo(x, y);
        } else {
          star.lineTo(x, y);
        }
      }
      star.close();
      canvas.drawPath(star, Paint()..color = const Color(0xffffff00));
      final picture = recorder.endRecording();
      final image = await picture.toImage(48, 32);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      if (!mounted || map != _map) return;
      await map.addImage('vn-flag', png!.buffer.asUint8List(), false, 1);
      await map.addGeoJsonSource('app-points', _cacDiem());
      await map.addCircleLayer(
        'app-points',
        'app-point-circles',
        const ml.CircleLayerProperties(
          circleRadius: 8,
          circleColor: [
            'match',
            ['get', 'kind'],
            'delivery',
            '#e53935',
            '#1976d2',
          ],
          circleStrokeColor: '#ffffff',
          circleStrokeWidth: 2,
        ),
      );
      if (!mounted || map != _map) return;
      _choNen?.cancel();
      setState(() {
        _sanSang = true;
        _loi = false;
      });
      widget.onMapReady?.call(map);
    } catch (_) {
      if (mounted) setState(() => _loi = true);
    }
  }

  Future<void> _ve(LatLng p, double zoom) async {
    try {
      await _map?.moveCamera(ml.CameraUpdate.newLatLngZoom(_diem(p), zoom));
    } catch (_) {
      if (mounted) setState(() => _loi = true);
    }
  }

  Future<void> _viTriToi() async {
    if (_dangLay || !_sanSang) return;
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
      _toi = LatLng(p.latitude, p.longitude);
      setState(() => _saiSo = p.accuracy);
      await _map?.setGeoJsonSource('app-points', _cacDiem());
      await _ve(_toi!, 16);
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

  Future<void> _tongQuan() async {
    try {
      await _map?.moveCamera(
        ml.CameraUpdate.newLatLngBounds(
          ml.LatLngBounds(
            southwest: const ml.LatLng(6, 102),
            northeast: const ml.LatLng(24, 118),
          ),
          left: 45,
          right: 45,
          top: 20,
          bottom: 20,
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _loi = true);
    }
  }

  Future<void> _moNguon() async {
    try {
      if (await launchUrl(
        Uri.parse('https://openfreemap.org/'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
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
    _choNen?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Bản đồ vector · OpenStreetMap'),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _sanSang && !_dangLay ? _viTriToi : null,
            icon: const Icon(Icons.my_location),
            label: Text(_dangLay ? 'Đang lấy vị trí…' : 'Vị trí của tôi'),
          ),
          OutlinedButton.icon(
            onPressed: _sanSang ? () => _ve(widget.viTri, 16) : null,
            icon: const Icon(Icons.location_on),
            label: const Text('Về điểm giao'),
          ),
          OutlinedButton.icon(
            onPressed: _sanSang ? _tongQuan : null,
            icon: const Icon(Icons.public),
            label: const Text('Xem Việt Nam và hai quần đảo'),
          ),
        ],
      ),
      FutureBuilder<String>(
        future: _diaChi,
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
        child: FutureBuilder<String>(
          future: _style,
          builder: (_, s) {
            if (s.hasError) {
              return const Center(
                child: Text('Chưa tải được cấu hình bản đồ.'),
              );
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return Stack(
              children: [
                ml.MapLibreMap(
                  // PlatformView nằm trong ListView: nhận cử chỉ ngay trong khung
                  // bản đồ, tránh trang cha giữ thao tác kéo trước native map.
                  gestureRecognizers: {
                    Factory<OneSequenceGestureRecognizer>(
                      () => EagerGestureRecognizer(),
                    ),
                  },
                  key: ValueKey(_lanTai),
                  styleString: s.data!,
                  initialCameraPosition: ml.CameraPosition(
                    target: _diem(widget.viTri),
                    zoom: 16,
                  ),
                  minMaxZoomPreference: const ml.MinMaxZoomPreference(3, 19),
                  trackCameraPosition: true,
                  onMapCreated: (c) => _map = c,
                  onStyleLoadedCallback: _styleDaTai,
                  compassEnabled: true,
                ),
                if (!_sanSang && !_loi)
                  const Center(child: CircularProgressIndicator()),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Column(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Phóng to bản đồ',
                        onPressed: !_sanSang
                            ? null
                            : () => _ve(
                                LatLng(
                                  _map!.cameraPosition!.target.latitude,
                                  _map!.cameraPosition!.target.longitude,
                                ),
                                (_map!.cameraPosition!.zoom + 1).clamp(3, 19),
                              ),
                        icon: const Icon(Icons.add),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Thu nhỏ bản đồ',
                        onPressed: !_sanSang
                            ? null
                            : () => _ve(
                                LatLng(
                                  _map!.cameraPosition!.target.latitude,
                                  _map!.cameraPosition!.target.longitude,
                                ),
                                (_map!.cameraPosition!.zoom - 1).clamp(3, 19),
                              ),
                        icon: const Icon(Icons.remove),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
      TextButton(
        onPressed: _moNguon,
        child: const Text(
          'OpenFreeMap · © OpenMapTiles · © OpenStreetMap contributors',
          style: TextStyle(fontSize: 11),
        ),
      ),
      const Text(
        'Điểm đỏ: điểm giao gợi ý · Điểm xanh: vị trí của tôi',
        style: TextStyle(fontSize: 12),
      ),
      if (_loi) ...[
        const Text(
          'Chưa tải được bản đồ đầy đủ. Hãy kiểm tra mạng và tải lại, hoặc dùng chỉ đường Google Maps.',
        ),
        TextButton(
          onPressed: () => setState(() {
            _sanSang = false;
            _loi = false;
            _map = null;
            _lanTai++;
            _taiStyle();
          }),
          child: const Text('Tải lại bản đồ'),
        ),
      ],
    ],
  );
}
