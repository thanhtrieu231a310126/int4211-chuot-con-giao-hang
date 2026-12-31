import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:app_client/services/ban_nhap_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  BanNhapService.boQuaTrongKiemThu = true;
  await testMain();
}
