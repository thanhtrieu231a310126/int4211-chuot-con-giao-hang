import 'package:app_client/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android luu doc xoa phien bang plugin that, HTTP gia lap', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final cu = prefs.getString(ApiService.khoaToken);
    try {
      await prefs.setString(ApiService.khoaToken, 'native-test-token');
      ApiService.token = null;
      ApiService.taoClientKiemThu = () => MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer native-test-token');
        return http.Response('{"nhan_don":true}', 200);
      });
      expect(await ApiService.khoiPhucPhien(), isTrue);
      await prefs.reload();
      expect(prefs.getString(ApiService.khoaToken), 'native-test-token');
      await ApiService.dangXuat();
      await prefs.reload();
      expect(prefs.containsKey(ApiService.khoaToken), isFalse);
      expect(await ApiService.khoiPhucPhien(), isFalse);
    } finally {
      ApiService.taoClientKiemThu = null;
      ApiService.token = null;
      if (cu == null) {
        await prefs.remove(ApiService.khoaToken);
      } else {
        await prefs.setString(ApiService.khoaToken, cu);
      }
    }
  });
}
