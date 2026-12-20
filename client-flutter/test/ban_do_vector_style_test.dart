import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Chỉ đánh giá tập biểu thức tên đang dùng để kiểm tra các tình huống nguồn.
// Việc MapLibre thực sự render vẫn phải kiểm tra riêng trên Android.
dynamic eval(dynamic e, Map<String, dynamic> p, bool trongVung) {
  if (e is! List) return e;
  switch (e.first) {
    case 'get':
      return p[e[1]];
    case 'has':
      return p.containsKey(e[1]);
    case 'within':
      return trongVung;
    case '==':
      return eval(e[1], p, trongVung) == eval(e[2], p, trongVung);
    case 'all':
      return e.skip(1).every((x) => eval(x, p, trongVung) == true);
    case 'coalesce':
      return e
          .skip(1)
          .map((x) => eval(x, p, trongVung))
          .firstWhere((x) => x != null, orElse: () => null);
    case 'case':
      for (var i = 1; i < e.length - 1; i += 2) {
        if (eval(e[i], p, trongVung) == true) {
          return eval(e[i + 1], p, trongVung);
        }
      }
      return eval(e.last, p, trongVung);
    case 'match':
      final input = eval(e[1], p, trongVung);
      for (var i = 2; i < e.length - 1; i += 2) {
        if (input == e[i]) return eval(e[i + 1], p, trongVung);
      }
      return eval(e.last, p, trongVung);
    default:
      throw StateError('Biểu thức chưa kiểm tra: ${e.first}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, dynamic> style;
  setUpAll(() async {
    style = jsonDecode(
      await rootBundle.loadString('assets/maps/vietnam-style.json'),
    );
  });
  test('Không dùng ảnh raster có chữ OSM; giữ nguồn vector và attribution', () {
    final sources = style['sources'] as Map;
    expect(sources['openmaptiles']['type'], 'vector');
    expect(
      sources['openmaptiles']['url'],
      'https://tiles.openfreemap.org/planet',
    );
    expect(jsonEncode(style), isNot(contains('tile.openstreetmap.org')));
    expect(style['glyphs'], startsWith('https://'));
    expect(
      (style['layers'] as List).where((l) => l['type'] == 'fill'),
      isNotEmpty,
    );
    expect(
      (style['layers'] as List).where((l) => l['type'] == 'line'),
      isNotEmpty,
    );
  });
  test('Mọi lớp tên nền trong vùng đảo bỏ nhãn hành chính nguồn, không đổi thành tên đảo sai', () {
    final labels = (style['layers'] as List).where(
      (l) =>
          l['type'] == 'symbol' &&
          !l['id'].toString().startsWith('vn-') &&
          l['layout']?['text-field'] != null,
    );
    for (final layer in labels) {
      final expression = layer['layout']['text-field'];
      for (final name in ['西沙区', '南沙区', '三沙市', '七连屿']) {
        expect(
          eval(expression, {
            'name': name,
            'name:vi': 'Tên hành chính nguồn',
            'class': 'city',
          }, true),
          '',
          reason: '${layer['id']}: $name',
        );
      }
      expect(
        eval(expression, {
          'name': '永兴岛',
          'name:vi': 'Đảo Phú Lâm',
          'class': 'island',
        }, true),
        '',
      );
      expect(
        eval(expression, {
          'name': 'Đường Lê Thánh Tôn',
          'class': 'minor',
        }, false),
        'Đường Lê Thánh Tôn',
      );
    }
  });
  test(
    'Lớp đảo chỉ lấy tên Việt có sẵn, không đoán tên; có cờ và scale theo zoom',
    () {
      final layers = style['layers'] as List;
      final island = layers.singleWhere((l) => l['id'] == 'vn-island-labels');
      expect(island['source-layer'], 'place');
      expect((island['filter'] as List)[3], equals(['has', 'name:vi']));
      final allowed = (island['filter'] as List).last[2][1] as List;
      expect(allowed, contains('Đảo Phú Lâm'));
      expect(allowed, isNot(contains('Balabac')));
      expect(allowed, isNot(contains('Palawan')));
      expect(
        eval(island['layout']['text-field'], {
          'name': '永兴岛',
          'name:vi': 'Đảo Phú Lâm',
        }, true),
        'Đảo Phú Lâm',
      );
      expect(
        eval(island['layout']['text-field'], {
          'name': 'Đảo Trường Sa',
          'name:vi': 'Đảo Trường Sa',
        }, true),
        'Đảo Trường Sa',
      );
      expect(island['layout']['icon-image'], 'vn-flag');
      final overview = layers.singleWhere(
        (l) => l['id'] == 'vn-archipelago-labels',
      );
      expect(overview['layout']['text-size'].first, 'interpolate');
      final features =
          style['sources']['vn-archipelagos']['data']['features'] as List;
      expect(
        features.map((f) => f['properties']['name']),
        containsAll([
          'Quần đảo Hoàng Sa\n(Việt Nam)',
          'Quần đảo Trường Sa\n(Việt Nam)',
        ]),
      );
    },
  );
}
