const express = require('express');
const { truyVan, trongGiaoDich } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { loi, boc } = require('../loi');
const { ngayHopLe, homNayVN } = require('../ngay');
const { donThanhCongTrongNgay } = require('../cod');

const router = express.Router();

// Câu SELECT chung cho phiếu đối soát, kèm tên shipper
const SELECT_PHIEU = `
  SELECT p.*, n.ho_ten AS ten_shipper
    FROM doi_soat_cod p
    JOIN shipper s ON s.id = p.shipper_id
    JOIN nguoi_dung n ON n.id = s.nguoi_dung_id`;

// Đối soát COD là việc về tiền nên chỉ vai trò QUAN_LY được làm, điều phối viên bị 403.

// GET /doi-soat?shipper=&ngay=&trangThai=   (UC-15: danh sách phiếu đối soát, mới nhất trước)
router.get('/', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const { shipper, ngay, trangThai } = req.query;
  const dieuKien = [];
  const thamSo = [];
  if (shipper) {
    if (!Number.isInteger(Number(shipper))) throw loi(400, 'shipper phải là số nguyên');
    thamSo.push(Number(shipper));
    dieuKien.push(`p.shipper_id = $${thamSo.length}`);
  }
  if (ngay) {
    if (!ngayHopLe(ngay)) throw loi(400, 'ngay phải có dạng YYYY-MM-DD');
    thamSo.push(ngay);
    dieuKien.push(`p.ngay = $${thamSo.length}`);
  }
  if (trangThai) {
    thamSo.push(trangThai);
    dieuKien.push(`p.trang_thai = $${thamSo.length}`);
  }
  const where = dieuKien.length ? 'WHERE ' + dieuKien.join(' AND ') : '';
  const r = await truyVan(`${SELECT_PHIEU} ${where} ORDER BY p.ngay DESC, p.shipper_id LIMIT 500`, thamSo);
  res.json(r.rows);
}));

// GET /doi-soat/:id   (chi tiết phiếu kèm danh sách đơn thành công của ngày đó và tổng COD tính lại)
router.get('/:id', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id)) throw loi(400, 'Mã phiếu không hợp lệ');
  const p = (await truyVan(`${SELECT_PHIEU} WHERE p.id = $1`, [id])).rows[0];
  if (!p) throw loi(404, 'Không tìm thấy phiếu đối soát');
  const cod = await donThanhCongTrongNgay({ query: truyVan }, p.shipper_id, p.ngay);
  res.json({ ...p, tongCodTinhLai: cod.tongCod, don: cod.don });
}));

// POST /doi-soat   body: { shipperId, ngay }
// Lập phiếu Chờ đối soát: backend tự cộng COD của các đơn giao thành công trong ngày (UC-15 bước 1).
// Mỗi shipper mỗi ngày chỉ có một phiếu (UNIQUE trong CSDL), lập lần hai trả 409.
router.post('/', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const { shipperId, ngay } = req.body || {};
  if (!Number.isInteger(shipperId)) throw loi(400, 'shipperId phải là số nguyên', { truong: 'shipperId' });
  if (!ngayHopLe(ngay)) throw loi(400, 'ngay phải có dạng YYYY-MM-DD', { truong: 'ngay' });
  if (ngay > homNayVN()) throw loi(400, 'Không lập phiếu cho ngày chưa tới', { truong: 'ngay' });

  const id = await trongGiaoDich(async (client) => {
    const s = (await client.query('SELECT id FROM shipper WHERE id = $1', [shipperId])).rows[0];
    if (!s) throw loi(404, 'Không tìm thấy shipper');
    const co = (await client.query(
      'SELECT id, trang_thai FROM doi_soat_cod WHERE shipper_id = $1 AND ngay = $2', [shipperId, ngay])).rows[0];
    if (co) throw loi(409, 'Shipper đã có phiếu đối soát cho ngày này', { phieuId: co.id, trangThai: co.trang_thai });

    const { tongCod } = await donThanhCongTrongNgay(client, shipperId, ngay);
    // Phiếu chờ: da_nop và chenh_lech để 0 giống dữ liệu mẫu, chỉ tính chênh lệch khi chốt (BR-10)
    const r = await client.query(
      `INSERT INTO doi_soat_cod (shipper_id, ngay, tong_cod, da_nop, chenh_lech, trang_thai)
       VALUES ($1, $2, $3, 0, 0, 'CHO_DOI_SOAT') RETURNING id`,
      [shipperId, ngay, tongCod]);
    return r.rows[0].id;
  });

  res.status(201).json((await truyVan(`${SELECT_PHIEU} WHERE p.id = $1`, [id])).rows[0]);
}));

// POST /doi-soat/:id/xac-nhan   body: { daNop }
// Điều phối nhập số tiền shipper thực nộp. Backend tính lại tong_cod tại thời điểm chốt,
// chenh_lech = da_nop - tong_cod: bằng 0 -> DA_KHOP, khác 0 -> CO_CHENH_LECH. Phiếu đã chốt thì 409.
router.post('/:id/xac-nhan', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id)) throw loi(400, 'Mã phiếu không hợp lệ');
  const daNop = Number(req.body && req.body.daNop);
  if (req.body?.daNop === undefined || req.body.daNop === null || req.body.daNop === '' || !Number.isFinite(daNop) || daNop < 0)
    throw loi(400, 'Số tiền đã nộp phải là số từ 0 trở lên', { truong: 'daNop' });

  await trongGiaoDich(async (client) => {
    // Khóa phiếu để hai người không cùng chốt một phiếu
    const p = (await client.query('SELECT * FROM doi_soat_cod WHERE id = $1 FOR UPDATE', [id])).rows[0];
    if (!p) throw loi(404, 'Không tìm thấy phiếu đối soát');
    if (p.trang_thai !== 'CHO_DOI_SOAT')
      throw loi(409, 'Phiếu đã chốt, không xác nhận lại được', { trangThai: p.trang_thai });

    const { tongCod } = await donThanhCongTrongNgay(client, p.shipper_id, p.ngay);
    // Làm tròn tới đồng để tránh sai số số thực (0.1 + 0.2)
    const chenhLech = Math.round((daNop - tongCod) * 100) / 100;
    // Trạng thái quyết định ở đây (BR-10): chênh lệch 0 là khớp, khác 0 là có chênh lệch
    await client.query(
      `UPDATE doi_soat_cod
          SET tong_cod = $2, da_nop = $3, chenh_lech = $4, trang_thai = $5
        WHERE id = $1`,
      [id, tongCod, daNop, chenhLech, chenhLech === 0 ? 'DA_KHOP' : 'CO_CHENH_LECH']);
  });

  res.json((await truyVan(`${SELECT_PHIEU} WHERE p.id = $1`, [id])).rows[0]);
}));

module.exports = router;
