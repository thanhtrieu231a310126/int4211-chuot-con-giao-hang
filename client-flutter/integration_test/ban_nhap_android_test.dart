import 'dart:convert';

import 'package:app_client/services/ban_nhap_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android lưu và đọc nháp bằng plugin thật, không gọi backend', (
    tester,
  ) async {
    const owner = 'native-integration-test-only';
    const id = 999999999;
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aWQAAAABJRU5ErkJggg==',
    );
    BanNhapService.boQuaTrongKiemThu = false;
    try {
      await BanNhapService.luu(
        owner,
        id,
        true,
        anh: png,
        ghiChu: 'Nháp Android',
        chuaRo: true,
      );
      final draft = await BanNhapService.doc(owner, id, true);
      expect(draft!.anh, png);
      expect(draft.ghiChu, 'Nháp Android');
      expect(draft.chuaRo, true);
      expect(await BanNhapService.doc('another-test-user', id, true), isNull);
    } finally {
      await BanNhapService.xoa(owner, id, true);
    }
  });
}
