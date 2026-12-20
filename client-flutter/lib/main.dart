import 'package:flutter/material.dart';

import 'screens/dang_nhap_screen.dart';
import 'screens/khoi_dong_screen.dart';

void main() {
  runApp(const AppClient());
}

class AppClient extends StatelessWidget {
  const AppClient({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chuột Con Giao Hàng',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A00),
          primary: const Color(0xFFE66300),
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F7F9),
        cardTheme: const CardThemeData(
          margin: EdgeInsets.symmetric(vertical: 8),
          elevation: 0,
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE8D8CB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE66300), width: 2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE66300),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
        useMaterial3: true,
      ),
      home: const KhoiDongScreen(),
      routes: {'/dang-nhap': (_) => const DangNhapScreen()},
    );
  }
}
