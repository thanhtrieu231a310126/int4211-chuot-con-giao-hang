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
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFDDE3EB)),
    ),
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
    padding: const EdgeInsets.only(top: 16, bottom: 12),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFE66300),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _empty(IconData icon, String text) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFE8EDF3),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFD9E1EB)),
    ),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF64748B), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF526176),
            ),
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

  Widget _tongTon(CodDangGiu ton) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9C3900), Color(0xFFC54C00)],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Tổng COD còn giữ',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          tienCod(ton.tongDangGiu),
          key: const ValueKey('tong-cod-con-giu'),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          ton.soNgay == 0
              ? 'Bạn không còn COD cần nộp.'
              : 'Cộng dồn ${ton.soNgay} ngày chưa nộp đủ',
          style: const TextStyle(fontSize: 13, color: Color(0xFFFFE9DB)),
        ),
        const Divider(height: 26, color: Color(0xFFDD8855)),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.layers_outlined, size: 16, color: Color(0xFFFFE9DB)),
            SizedBox(width: 7),
            Expanded(
              child: Text(
                'Toàn kỳ · không phụ thuộc ngày đang xem',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Color(0xFFFFE9DB),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _ngayConGiu(CodConGiuNgay ngay) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEAD9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.event_note_outlined,
                color: Color(0xFFAA4400),
                size: 20,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hienNgayCod(ngay.ngay),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${ngay.soDon} đơn giao thành công',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 24, color: Color(0xFFE4E9F0)),
        _moneyRow('Còn giữ', ngay.conGiu, bold: true),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: _badge(
            ngay.trangThaiPhieu == null
                ? 'Chưa có phiếu'
                : ngay.trangThaiPhieu == 'CHO_DOI_SOAT'
                ? 'Chờ đối soát'
                : 'Có chênh lệch',
            const Color(0xFF9B4700),
            const Color(0xFFFFF0DD),
          ),
        ),
      ],
    ),
  );

  Widget _boLocNgay(TongQuanCod data) => Container(
    margin: const EdgeInsets.only(top: 16, bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFDDE7F3),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFC2D1E4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.manage_search_rounded, color: Color(0xFF294B73)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Chi tiết theo ngày',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF294B73),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        const Text(
          'Chọn ngày để xem tiền thu và đối soát bên dưới',
          style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF486384)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _chonNgay,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF294B73),
            side: const BorderSide(color: Color(0xFFB3C4DA)),
          ),
          icon: const Icon(Icons.calendar_today_outlined, size: 17),
          label: Text(
            _ngayChon == null
                ? 'Hôm nay · ${hienNgayCod(data.ngay)}'
                : hienNgayCod(data.ngay),
          ),
        ),
        if (_ngayChon != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                _ngayChon = null;
                _taiLai();
              },
              child: const Text('Hôm nay'),
            ),
          ),
      ],
    ),
  );

  Widget _summary(TongQuanCod data) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _boLocNgay(data),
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
    backgroundColor: const Color(0xFFEDF1F6),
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
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (index == 1) _section('Các ngày còn giữ'),
                            _ngayConGiu(ton.theoNgay[index - 1]),
                          ],
                        );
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
