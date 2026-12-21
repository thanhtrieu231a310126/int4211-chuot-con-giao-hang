import 'package:flutter/material.dart';

import '../models/don_hang.dart';
import '../models/lich_su_giao.dart';
import '../services/api_service.dart';
import '../widgets/anh_bang_chung.dart';

class LichSuGiaoScreen extends StatefulWidget {
  final DonHang don;
  const LichSuGiaoScreen({super.key, required this.don});
  @override
  State<LichSuGiaoScreen> createState() => _LichSuGiaoScreenState();
}

class _LichSuGiaoScreenState extends State<LichSuGiaoScreen> {
  late Future<List<MocGiaoHang>> _duLieu;
  int _lanTai = 0;
  @override
  void initState() {
    super.initState();
    _duLieu = _lay();
  }

  Future<List<MocGiaoHang>> _lay() async {
    try {
      return await ApiService.layLichSuGiao(widget.don.id);
    } on PhienDangNhapHetHan {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(PhienDangNhapHetHan().toString())),
        );
      });
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Lịch sử giao hàng'),
      actions: [
        IconButton(
          tooltip: 'Tải lại lịch sử',
          icon: const Icon(Icons.refresh),
          onPressed: () {
            setState(() {
              _lanTai++;
              _duLieu = _lay();
            });
          },
        ),
      ],
    ),
    body: FutureBuilder<List<MocGiaoHang>>(
      future: _duLieu,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _duLieu = _lay();
                    }),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          );
        }
        final ds = snapshot.data!;
        if (ds.isEmpty) {
          return const Center(child: Text('Đơn chưa có lịch sử giao hàng.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: ds.length,
          itemBuilder: (context, i) {
            final moc = ds[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moc.tenTrangThai,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(moc.gioVietNam),
                    if (moc.nguoiCapNhat.isNotEmpty)
                      Text('Người cập nhật: ${moc.nguoiCapNhat}'),
                    if (moc.lyDo.isNotEmpty) Text('Lý do: ${moc.lyDo}'),
                    if (moc.ghiChu.isNotEmpty) Text(moc.ghiChu),
                    if (moc.anhUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AnhBangChung(
                        key: ValueKey('$_lanTai-${moc.anhUrl}'),
                        url: moc.anhUrl,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
