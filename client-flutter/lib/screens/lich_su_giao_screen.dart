import '../widgets/phan_vung.dart';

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
          return const Padding(
            padding: EdgeInsets.all(16),
            child: InfoBand(
              title: 'Đơn chưa có lịch sử giao hàng.',
              icon: Icons.history,
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: ds.length,
          itemBuilder: (context, i) {
            final moc = ds[i];
            return Card(
              color: moc.trangThai == 'THAT_BAI'
                  ? const Color(0xFFFFF0ED)
                  : moc.trangThai == 'THANH_CONG'
                  ? const Color(0xFFEAF5EF)
                  : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: moc.trangThai == 'THAT_BAI'
                                ? const Color(0xFFFFDCD5)
                                : moc.trangThai == 'THANH_CONG'
                                ? const Color(0xFFCEE9DA)
                                : const Color(0xFFDCE8F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            moc.trangThai == 'THANH_CONG'
                                ? Icons.check_circle_outline
                                : moc.trangThai == 'THAT_BAI'
                                ? Icons.error_outline
                                : Icons.local_shipping_outlined,
                            size: 20,
                            color: moc.trangThai == 'THAT_BAI'
                                ? const Color(0xFFB42318)
                                : moc.trangThai == 'THANH_CONG'
                                ? const Color(0xFF067647)
                                : const Color(0xFFE66300),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                moc.tenTrangThai,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1D2939),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                moc.gioVietNam,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF667085),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFEAECF0)),
                    if (moc.nguoiCapNhat.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Người cập nhật: ${moc.nguoiCapNhat}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ),
                    if (moc.lyDo.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Lý do: ${moc.lyDoHienThi}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    if (moc.ghiChu.isNotEmpty) Text(moc.ghiChuHienThi),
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
