import 'package:flutter/material.dart';

import '../models/cod.dart';
import '../services/api_service.dart';

class _DuLieuCod {
  final TongQuanCod ngay;
  final CodDangGiu ton;
  const _DuLieuCod(this.ngay, this.ton);
}

class CodScreen extends StatefulWidget {
  const CodScreen({super.key});
  @override
  State<CodScreen> createState() => _CodScreenState();
}

class _CodScreenState extends State<CodScreen> {
  late Future<_DuLieuCod> _duLieu;
  String? _ngayChon;
  int _lanTai = 0;

  @override
  void initState() {
    super.initState();
    _duLieu = _lay();
  }

  Future<_DuLieuCod> _lay() async {
    final lan = ++_lanTai;
    try {
      final results = await Future.wait<Object>([
        ApiService.layCod(ngay: _ngayChon),
        ApiService.layCodDangGiu(),
      ]);
      return _DuLieuCod(results[0] as TongQuanCod, results[1] as CodDangGiu);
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
    final homNay = ApiService.gioHienTai.toUtc().add(const Duration(hours: 7));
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

  static const _ink = Color(0xFF1D2939);
  static const _muted = Color(0xFF667085);

  Widget _card(Widget child, {Color color = Colors.white}) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    elevation: 0,
    color: color,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _badge(String text, Color color, Color background) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
    ),
  );

  Widget _moneyRow(String label, num value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            tienCod(value),
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 14,
              color: _ink,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    ),
  );

  Widget _empty(IconData icon, String text) => _card(
    Row(
      children: [
        Icon(icon, color: _muted, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, height: 1.5, color: _muted),
          ),
        ),
      ],
    ),
  );

  Widget _phieu(PhieuCod phieu) {
    final cho = phieu.trangThai == 'CHO_DOI_SOAT';
    final khop = phieu.trangThai == 'DA_KHOP';
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                hienNgayCod(phieu.ngay),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              _badge(
                phieu.tenTrangThai,
                cho
                    ? const Color(0xFFB54708)
                    : khop
                    ? const Color(0xFF067647)
                    : const Color(0xFFB42318),
                cho
                    ? const Color(0xFFFFF4E5)
                    : khop
                    ? const Color(0xFFECFDF3)
                    : const Color(0xFFFEF3F2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _moneyRow('Tổng trên phiếu', phieu.tong),
          _moneyRow('Đã nộp', phieu.daNop, bold: true),
          if (!cho) ...[
            const Divider(height: 16, color: Color(0xFFEAECF0)),
            _moneyRow('Chênh lệch', phieu.chenhLech),
          ],
        ],
      ),
    );
  }

  Widget _tongTon(CodDangGiu ton) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tổng COD còn giữ',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF93370D),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tienCod(ton.tongDangGiu),
          key: const ValueKey('tong-cod-con-giu'),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Color(0xFF7A2E0E),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          ton.soNgay == 0
              ? 'Bạn không còn COD cần nộp.'
              : 'Cộng dồn ${ton.soNgay} ngày chưa nộp đủ',
          style: const TextStyle(fontSize: 13, color: Color(0xFF93370D)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Toàn kỳ · không phụ thuộc ngày đang xem',
          style: TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    ),
    color: const Color(0xFFFFF3E8),
  );

  Widget _ngayConGiu(CodConGiuNgay ngay) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          hienNgayCod(ngay.ngay),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _moneyRow('Còn giữ', ngay.conGiu, bold: true),
        Text(
          '${ngay.soDon} đơn · ${ngay.trangThaiPhieu == null
              ? 'Chưa có phiếu'
              : ngay.trangThaiPhieu == 'CHO_DOI_SOAT'
              ? 'Chờ đối soát'
              : 'Có chênh lệch'}',
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    ),
  );

  Widget _summary(TongQuanCod data) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section('Chi tiết ngày ${hienNgayCod(data.ngay)}'),
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _moneyRow('Đã thu', data.tong, bold: true),
            Text(
              '${data.soDon} đơn giao thành công',
              style: const TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
      ),
      _section('Đối soát trong ngày'),
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          data.daDoiSoat ? 'Đã chốt đối soát' : 'Chưa chốt đối soát',
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ),
      if (data.phieu != null)
        _phieu(data.phieu!)
      else
        _empty(
          Icons.receipt_long_outlined,
          'Chưa có phiếu đối soát cho ngày này.',
        ),
      _section('Đơn giao thành công (${data.don.length})'),
      if (data.don.isEmpty)
        _empty(
          Icons.inventory_2_outlined,
          'Chưa có đơn giao thành công trong ngày này.',
        ),
    ],
  );

  Widget _don(DonCod don) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(don.maDon, style: const TextStyle(fontSize: 12, color: _muted)),
        const SizedBox(height: 5),
        Text(
          don.nguoiNhan,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: _ink,
          ),
        ),
        if (don.phuongXa.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            don.phuongXa,
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
        ],
        const SizedBox(height: 8),
        _moneyRow('Tiền thu hộ', don.tien, bold: true),
        Text(
          'Giao lúc ${don.gioGiao}',
          style: const TextStyle(fontSize: 12, color: _muted),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F7F9),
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
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _chonNgay,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFE4E7EC)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      _ngayChon == null
                          ? 'Hôm nay · ${hienNgayCod(ngayCod(ApiService.gioHienTai.toUtc().add(const Duration(hours: 7))))}'
                          : hienNgayCod(_ngayChon!),
                    ),
                  ),
                ),
                if (_ngayChon != null) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      _ngayChon = null;
                      _taiLai();
                    },
                    child: const Text('Hôm nay'),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<_DuLieuCod>(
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
                final data = snapshot.data!.ngay;
                final ton = snapshot.data!.ton;
                return RefreshIndicator(
                  onRefresh: _taiLai,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount:
                        3 +
                        ton.theoNgay.length +
                        data.don.length +
                        data.lichSu.length,
                    itemBuilder: (context, index) {
                      if (index == 0) return _tongTon(ton);
                      if (index <= ton.theoNgay.length) {
                        return _ngayConGiu(ton.theoNgay[index - 1]);
                      }
                      final dailyIndex = index - ton.theoNgay.length - 1;
                      if (dailyIndex == 0) return _summary(data);
                      if (dailyIndex <= data.don.length) {
                        return _don(data.don[dailyIndex - 1]);
                      }
                      if (dailyIndex == data.don.length + 1) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _section('Lịch sử đối soát gần nhất'),
                            if (data.lichSu.isEmpty)
                              _empty(
                                Icons.history,
                                'Chưa có lịch sử đối soát.',
                              ),
                          ],
                        );
                      }
                      return _phieu(
                        data.lichSu[dailyIndex - data.don.length - 2],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
