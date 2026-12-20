import 'package:flutter/material.dart';

import '../models/cod.dart';
import '../services/api_service.dart';

class CodScreen extends StatefulWidget {
  const CodScreen({super.key});
  @override
  State<CodScreen> createState() => _CodScreenState();
}

class _CodScreenState extends State<CodScreen> {
  late Future<TongQuanCod> _duLieu;
  String? _ngayChon;
  int _lanTai = 0;

  @override
  void initState() {
    super.initState();
    _duLieu = _lay();
  }

  Future<TongQuanCod> _lay() async {
    final lan = ++_lanTai;
    try {
      return await ApiService.layCod(ngay: _ngayChon);
    } on PhienDangNhapHetHan {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || lan != _lanTai) return;
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/dang-nhap', (_) => false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(PhienDangNhapHetHan().toString())),
        );
      });
      rethrow;
    }
  }

  Future<void> _taiLai() async {
    setState(() {
      _duLieu = _lay();
    });
    try {
      await _duLieu;
    } catch (_) {
      /* FutureBuilder hien loi. */
    }
  }

  Future<void> _chonNgay() async {
    final homNay = DateTime.now().toUtc().add(const Duration(hours: 7));
    final ngay = await showDatePicker(
      context: context,
      initialDate: _ngayChon == null ? homNay : DateTime.parse(_ngayChon!),
      firstDate: DateTime(2000),
      lastDate: DateTime(homNay.year, homNay.month, homNay.day),
      helpText: 'Chọn ngày xem COD',
      cancelText: 'Hủy',
      confirmText: 'Xem',
    );
    if (ngay == null || !mounted) return;
    _ngayChon = ngayCod(ngay);
    await _taiLai();
  }

  Widget _phieu(PhieuCod phieu) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hienNgayCod(phieu.ngay),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Chip(
            avatar: phieu.trangThai != 'CHO_DOI_SOAT' && phieu.chenhLech == 0
                ? const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: Colors.green,
                  )
                : null,
            label: Text(phieu.tenTrangThai),
            backgroundColor: phieu.trangThai == 'CHO_DOI_SOAT'
                ? Colors.orange.shade100
                : phieu.chenhLech == 0
                ? Colors.green.shade100
                : Colors.red.shade100,
          ),
          Text('Tổng trên phiếu: ${tienCod(phieu.tong)}'),
          Text('Đã nộp: ${tienCod(phieu.daNop)}'),
          if (phieu.trangThai != 'CHO_DOI_SOAT')
            Text('Chênh lệch: ${tienCod(phieu.chenhLech)}'),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('COD của tôi'),
      actions: [
        IconButton(
          onPressed: _taiLai,
          tooltip: 'Làm mới COD',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _chonNgay,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  _ngayChon == null ? 'Chọn ngày' : hienNgayCod(_ngayChon!),
                ),
              ),
              TextButton(
                onPressed: () {
                  _ngayChon = null;
                  _taiLai();
                },
                child: const Text('Hôm nay'),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<TongQuanCod>(
            future: _duLieu,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          snapshot.error.toString().replaceFirst(
                            'Exception: ',
                            '',
                          ),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _taiLai,
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final data = snapshot.data!;
              return RefreshIndicator(
                onRefresh: _taiLai,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: 2 + data.don.length + data.lichSu.length,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Ngày ${hienNgayCod(data.ngay)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          Card(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Tổng COD giao thành công',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(
                                    tienCod(data.tong),
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                  Text('${data.soDon} đơn giao thành công'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Chưa trừ tiền đã nộp',
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Đối soát ngày đã chọn',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            data.daDoiSoat
                                ? 'Đã chốt đối soát'
                                : 'Chưa chốt đối soát',
                          ),
                          if (data.phieu == null)
                            const Text('Chưa có phiếu đối soát cho ngày này.')
                          else
                            _phieu(data.phieu!),
                          const SizedBox(height: 20),
                          Text(
                            'Đơn giao thành công',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (data.don.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Không có đơn giao thành công trong ngày này.',
                              ),
                            ),
                        ],
                      );
                    }
                    if (index <= data.don.length) {
                      final don = data.don[index - 1];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${don.maDon} · ${don.nguoiNhan}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (don.phuongXa.isNotEmpty) Text(don.phuongXa),
                              Text('COD: ${tienCod(don.tien)}'),
                              Text('Giao lúc ${don.gioGiao}'),
                            ],
                          ),
                        ),
                      );
                    }
                    if (index == data.don.length + 1) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          Text(
                            'Lịch sử đối soát gần nhất',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),

                          if (data.lichSu.isEmpty)
                            const Text('Chưa có lịch sử đối soát.'),
                        ],
                      );
                    }
                    return _phieu(data.lichSu[index - data.don.length - 2]);
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
