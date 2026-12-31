import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'dang_nhap_screen.dart';
import 'ds_don_screen.dart';

class KhoiDongScreen extends StatefulWidget {
  const KhoiDongScreen({super.key});
  @override
  State<KhoiDongScreen> createState() => _KhoiDongScreenState();
}

class _KhoiDongScreenState extends State<KhoiDongScreen> {
  late Future<bool> _phien;
  @override
  void initState() {
    super.initState();
    _phien = ApiService.khoiPhucPhien();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _phien,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error is MayChuGioiHan
                        ? snapshot.error.toString()
                        : 'Chưa kiểm tra được phiên đăng nhập. Bạn hãy kiểm tra kết nối rồi thử lại.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _phien = ApiService.khoiPhucPhien();
                    }),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return snapshot.data == true
          ? const DsDonScreen()
          : const DangNhapScreen();
    },
  );
}
