import 'dart:async';
import 'dart:convert';

import 'package:app_client/services/ban_do_service.dart';
import 'package:app_client/widgets/ban_do_osm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

class DiaChiKiemThu extends BanDoService {
  @override
  Future<String> diaChiTaiDiem(LatLng p) async => 'Địa chỉ kiểm thử hiển thị';
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Vector native: tên đảo Việt và cờ, không vẽ lại nhãn hành chính nguồn',
    (tester) async {
      final ready = Completer<ml.MapLibreMapController>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BanDoOsm(
                viTri: const LatLng(16.833, 112.333),
                dichVu: DiaChiKiemThu(),
                onMapReady: (c) {
                  if (!ready.isCompleted) ready.complete(c);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      for (var i = 0; i < 120 && !ready.isCompleted; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(
        ready.isCompleted,
        isTrue,
        reason: 'MapLibre phải tạo xong style native',
      );
      final controller = await ready.future;
      final style = jsonDecode(
        await rootBundle.loadString('assets/maps/vietnam-style.json'),
      ) as Map;
      final baseLabels = (style['layers'] as List)
          .where(
            (l) =>
                l['type'] == 'symbol' &&
                !l['id'].toString().startsWith('vn-') &&
                l['layout']?['text-field'] != null,
          )
          .map((l) => l['id'] as String)
          .toList();
      final mapRect = Rect.fromLTWH(
        0,
        0,
        tester.getSize(find.byType(ml.MapLibreMap)).width,
        320,
      );
      Future<List<Map>> query(List<String> ids) async =>
          (await controller.queryRenderedFeaturesInRect(
            mapRect,
            ids,
            null,
          )).map((f) => f is String ? jsonDecode(f) as Map : f as Map).toList();
      Future<List<Map>> waitFor(
        List<String> ids,
        bool Function(List<Map>) matches,
      ) async {
        for (var i = 0; i < 40; i++) {
          final features = await query(ids);
          if (matches(features)) return features;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        throw StateError('Không có đủ nhãn vector sau khi chờ tải: $ids');
      }

      for (final scene in [
        (16.833, 112.333, 'Đảo Phú Lâm'),
        (8.64, 111.92, 'Đảo Trường Sa'),
      ]) {
        await controller.moveCamera(
          ml.CameraUpdate.newLatLngZoom(ml.LatLng(scene.$1, scene.$2), 12),
        );
        final features = (await tester.runAsync(
          () => waitFor([
            'vn-island-labels',
          ], (fs) => fs.any((f) => f['properties']['name:vi'] == scene.$3)),
        ))!;
        expect(
          features.any((f) => f['properties']['name:vi'] == scene.$3),
          isTrue,
        );
        final old = (await tester.runAsync(() => query(baseLabels)))!;
        expect(
          old,
          isEmpty,
          reason: 'Tên hành chính/đường nguồn trong vùng kiểm tra phải không được vẽ',
        );
        debugPrint('VECTOR_ANDROID_OK ${scene.$3}');
      }
      await controller.moveCamera(
        ml.CameraUpdate.newLatLngZoom(const ml.LatLng(16.5, 112), 7),
      );
      final overview = (await tester.runAsync(
        () => waitFor(
          ['vn-archipelago-labels'],
          (fs) => fs.any(
            (f) => f['properties']['name'].toString().contains('Hoàng Sa'),
          ),
        ),
      ))!;
      expect(overview, isNotEmpty);
      await controller.moveCamera(
        ml.CameraUpdate.newLatLngZoom(const ml.LatLng(10.776, 106.7), 16),
      );
      final streets = (await tester.runAsync(
        () => waitFor(baseLabels, (fs) => fs.isNotEmpty),
      ))!;
      expect(streets, isNotEmpty);
      debugPrint('VECTOR_ANDROID_OK đường phố TP.HCM');
      await tester.ensureVisible(find.byType(ml.MapLibreMap));
      await tester.pump();
      final beforeDrag = controller.cameraPosition!.target;
      await tester.drag(find.byType(ml.MapLibreMap), const Offset(0, -90));
      await tester.pump(const Duration(seconds: 1));
      expect(
        controller.cameraPosition!.target,
        isNot(beforeDrag),
        reason: 'Vuốt trong khung phải di chuyển native map thay vì trang cha',
      );
      debugPrint('VECTOR_ANDROID_OK vuốt dọc trong bản đồ');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
