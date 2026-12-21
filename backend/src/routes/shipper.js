const express = require('express');
const bcrypt = require('bcryptjs');
const { truyVan, trongGiaoDich } = require('../db');
const { xacThuc, choPhep, DIEU_HANH } = require('../middleware/auth');
const { loi, boc } = require('../loi');
const { ngayHopLe, homNayVN } = require('../ngay');
const { donThanhCongTrongNgay, codDangGiu } = require('../cod');

const router = express.Router();

const TRANG_THAI_SHIPPER = ['RANH', 'BAN', 'NGHI'];
const LOAI_GIAY_TO = ['CCCD', 'GPLX', 'DANG_KY_XE'];

// Câu SELECT chung cho một shipper: kèm thông tin tài khoản, khu vực và số đơn đang cầm
const SELECT_SHIPPER = `
  SELECT s.id, n.ho_ten, n.sdt, n.email, s.bien_so, s.khu_vuc_phu_trach,
         k.ten AS ten_khu_vuc, k.phuong_xa,
         s.trang_thai, s.so_don_toi_da,
         (SELECT COUNT(*)::int FROM don_giao d
           WHERE d.shipper_id = s.id
             AND d.trang_thai IN ('DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO')) AS so_don_dang_cam
    FROM shipper s
    JOIN nguoi_dung n ON n.id = s.nguoi_dung_id
    LEFT JOIN khu_vuc k ON k.id = s.khu_vuc_phu_trach`;

// GET /shipper   (điều phối xem danh sách shipper, số đơn đang cầm và khu vực trước khi gán)
router.get('/', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const r = await truyVan(`${SELECT_SHIPPER} ORDER BY s.id`);
  res.json(r.rows);
}));

// GET /shipper/toi/don   (đơn của shipper đang đăng nhập, dùng cho app Flutter)
router.get('/toi/don', xacThuc, choPhep('SHIPPER'), boc(async (req, res) => {
  // Mã shipper lấy từ token, không nhận từ app, để shipper không xem được đơn của người khác
  const r = await truyVan(
    `SELECT d.*, k.phuong_xa, k.ten AS ten_khu_vuc
       FROM don_giao d
       JOIN shipper s ON s.id = d.shipper_id
       JOIN khu_vuc k ON k.id = d.khu_vuc_id
      WHERE s.nguoi_dung_id = $1
        AND d.trang_thai IN ('DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO')
      ORDER BY d.han_giao NULLS LAST, d.id`,
    [req.nguoiDung.id]);
  res.json(r.rows);
}));

// Thông tin shipper đang đăng nhập, dùng chung cho GET /toi và PATCH /toi/trang-thai
async function layShipperCuaToi(nguoiDungId) {
  const r = await truyVan(
    `SELECT s.id, n.ho_ten, s.bien_so, s.khu_vuc_phu_trach, s.trang_thai, s.so_don_toi_da,
            (s.trang_thai <> 'NGHI') AS nhan_don,
            (SELECT COUNT(*)::int FROM don_giao d
              WHERE d.shipper_id = s.id
                AND d.trang_thai IN ('DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO')) AS so_don_dang_cam
       FROM shipper s
       JOIN nguoi_dung n ON n.id = s.nguoi_dung_id
      WHERE s.nguoi_dung_id = $1`,
    [nguoiDungId]);
  if (!r.rows[0]) throw loi(404, 'Tài khoản chưa có hồ sơ shipper');
  return r.rows[0];
}

// GET /shipper/toi   (app Flutter lấy trạng thái nhận đơn hiện tại để hiện công tắc)
router.get('/toi', xacThuc, choPhep('SHIPPER'), boc(async (req, res) => {
  res.json(await layShipperCuaToi(req.nguoiDung.id));
}));

// PATCH /shipper/toi/trang-thai   body: { nhanDon: true | false }
// Bật nhận đơn -> RANH, tắt -> NGHI. Shipper đang NGHI thì điều phối không gán đơn mới được.
router.patch('/toi/trang-thai', xacThuc, choPhep('SHIPPER'), boc(async (req, res) => {
  const { nhanDon } = req.body;
  if (typeof nhanDon !== 'boolean') throw loi(400, 'nhanDon phải là true hoặc false');
  await truyVan(
    'UPDATE shipper SET trang_thai = $1 WHERE nguoi_dung_id = $2',
    [nhanDon ? 'RANH' : 'NGHI', req.nguoiDung.id]);
  res.json(await layShipperCuaToi(req.nguoiDung.id));
}));

// GET /shipper/toi/cod?ngay=YYYY-MM-DD   (UC-14: COD đang giữ trong một ngày, mặc định hôm nay)
// COD chỉ tính đơn giao THÀNH CÔNG (BR-09). "Ngày" là ngày của lần chuyển sang THANH_CONG, giờ Việt Nam.
router.get('/toi/cod', xacThuc, choPhep('SHIPPER'), boc(async (req, res) => {
  const ngay = req.query.ngay || homNayVN();
  if (!ngayHopLe(ngay)) throw loi(400, 'ngay phải có dạng YYYY-MM-DD');
  const toi = await layShipperCuaToi(req.nguoiDung.id);

  const [cod, phieu, lichSu] = await Promise.all([
    donThanhCongTrongNgay({ query: truyVan }, toi.id, ngay),
    truyVan('SELECT * FROM doi_soat_cod WHERE shipper_id = $1 AND ngay = $2', [toi.id, ngay]),
    truyVan(
      `SELECT id, ngay, tong_cod, da_nop, chenh_lech, trang_thai
         FROM doi_soat_cod WHERE shipper_id = $1 ORDER BY ngay DESC LIMIT 14`,
      [toi.id]),
  ]);

  const p = phieu.rows[0] || null;
  res.json({
    ngay,
    tongCod: cod.tongCod,
    soDon: cod.don.length,
    // Đã đối soát khi phiếu của ngày đó đã chốt (khớp hoặc có chênh lệch)
    daDoiSoat: Boolean(p && p.trang_thai !== 'CHO_DOI_SOAT'),
    phieu: p,
    don: cod.don,
    lichSuDoiSoat: lichSu.rows,
  });
}));

// GET /shipper/toi/cod/dang-giu   (COD shipper còn giữ, cộng dồn qua mọi ngày chưa nộp đủ)
// Ngày chưa có phiếu hoặc phiếu còn CHO_DOI_SOAT: còn giữ toàn bộ COD ngày đó.
// Phiếu DA_KHOP: đã nộp đủ. Phiếu CO_CHENH_LECH: còn giữ phần nộp thiếu (nộp dư thì tính 0).
router.get('/toi/cod/dang-giu', xacThuc, choPhep('SHIPPER'), boc(async (req, res) => {
  const toi = await layShipperCuaToi(req.nguoiDung.id);
  res.json(await codDangGiu({ query: truyVan }, toi.id));
}));

// ===== Quản lý shipper (UC-04): điều phối được xem, chỉ quản lý được thêm / sửa =====

// Đọc và kiểm tra các trường shipper có gửi lên. batBuoc = true khi thêm mới.
function docDuLieuShipper(body, batBuoc) {
  const kq = {};
  const chuoi = (ten, toiDa, buoc) => {
    const v = body[ten];
    if (v === undefined) {
      if (buoc) throw loi(400, `Thiếu ${ten}`, { truong: ten });
      return;
    }
    if (typeof v !== 'string' || !v.trim() || v.length > toiDa)
      throw loi(400, `${ten} không hợp lệ (chuỗi, tối đa ${toiDa} ký tự)`, { truong: ten });
    kq[ten] = v.trim();
  };
  chuoi('hoTen', 100, batBuoc);
  chuoi('sdt', 20, batBuoc);
  chuoi('bienSo', 20, batBuoc);
  if (kq.sdt && !/^0\d{9,10}$/.test(kq.sdt))
    throw loi(400, 'Số điện thoại phải gồm 10–11 chữ số, bắt đầu bằng 0', { truong: 'sdt' });

  if (body.khuVucPhuTrach !== undefined) {
    if (!Number.isInteger(body.khuVucPhuTrach)) throw loi(400, 'khuVucPhuTrach phải là mã khu vực', { truong: 'khuVucPhuTrach' });
    kq.khuVucPhuTrach = body.khuVucPhuTrach;
  } else if (batBuoc) throw loi(400, 'Thiếu khuVucPhuTrach', { truong: 'khuVucPhuTrach' });

  if (body.soDonToiDa !== undefined) {
    if (!Number.isInteger(body.soDonToiDa) || body.soDonToiDa <= 0 || body.soDonToiDa > 50)
      throw loi(400, 'soDonToiDa phải là số nguyên từ 1 đến 50', { truong: 'soDonToiDa' });
    kq.soDonToiDa = body.soDonToiDa;
  }
  if (body.trangThai !== undefined) {
    if (!TRANG_THAI_SHIPPER.includes(body.trangThai))
      throw loi(400, 'trangThai phải là RANH, BAN hoặc NGHI', { truong: 'trangThai' });
    kq.trangThai = body.trangThai;
  }
  return kq;
}

async function kiemTraKhuVuc(client, khuVucId) {
  if (khuVucId === undefined) return;
  const k = (await client.query('SELECT id FROM khu_vuc WHERE id = $1', [khuVucId])).rows[0];
  if (!k) throw loi(400, 'Khu vực không có trong danh mục', { truong: 'khuVucPhuTrach' });
}

// SĐT không có UNIQUE trong CSDL nên backend tự kiểm tra trùng (bỏ qua chính người đang sửa)
async function kiemTraTrungSdt(client, sdt, boQuaNguoiDungId) {
  if (!sdt) return;
  const t = (await client.query(
    'SELECT id FROM nguoi_dung WHERE sdt = $1 AND id IS DISTINCT FROM $2', [sdt, boQuaNguoiDungId || null])).rows[0];
  if (t) throw loi(409, 'Số điện thoại đã được dùng cho tài khoản khác', { truong: 'sdt' });
}

// POST /shipper   (thêm shipper: tạo tài khoản đăng nhập + hồ sơ shipper trong một transaction)
// body: { email, matKhau, hoTen, sdt, bienSo, khuVucPhuTrach, soDonToiDa? }
router.post('/', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const body = req.body || {};
  const tt = docDuLieuShipper(body, true);
  const { email, matKhau } = body;
  if (typeof email !== 'string' || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 255)
    throw loi(400, 'Email không hợp lệ', { truong: 'email' });
  if (typeof matKhau !== 'string' || matKhau.length < 6 || matKhau.length > 72)
    throw loi(400, 'Mật khẩu phải từ 6 đến 72 ký tự', { truong: 'matKhau' });

  const id = await trongGiaoDich(async (client) => {
    await kiemTraKhuVuc(client, tt.khuVucPhuTrach);
    const trungEmail = (await client.query(
      'SELECT id FROM nguoi_dung WHERE lower(email) = lower($1)', [email])).rows[0];
    if (trungEmail) throw loi(409, 'Email đã được dùng', { truong: 'email' });
    await kiemTraTrungSdt(client, tt.sdt);

    // Mật khẩu chỉ lưu dạng băm (BR-02)
    const hash = await bcrypt.hash(matKhau, 10);
    const nd = await client.query(
      `INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro)
       VALUES ($1, $2, $3, $4, 'SHIPPER') RETURNING id`,
      [email.trim().toLowerCase(), hash, tt.hoTen, tt.sdt]);
    const s = await client.query(
      `INSERT INTO shipper (nguoi_dung_id, bien_so, khu_vuc_phu_trach, so_don_toi_da)
       VALUES ($1, $2, $3, COALESCE($4, 5)) RETURNING id`,
      [nd.rows[0].id, tt.bienSo, tt.khuVucPhuTrach, tt.soDonToiDa ?? null]);
    return s.rows[0].id;
  });

  res.status(201).json((await truyVan(`${SELECT_SHIPPER} WHERE s.id = $1`, [id])).rows[0]);
}));

// GET /shipper/:id   (chi tiết shipper kèm giấy tờ)
router.get('/:id', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id)) throw loi(400, 'Mã shipper không hợp lệ');
  const s = (await truyVan(`${SELECT_SHIPPER} WHERE s.id = $1`, [id])).rows[0];
  if (!s) throw loi(404, 'Không tìm thấy shipper');
  const giayTo = await truyVan(
    'SELECT id, loai, so_giay_to, anh_url, ngay_het_han FROM giay_to_shipper WHERE shipper_id = $1 ORDER BY id', [id]);
  res.json({ ...s, giayTo: giayTo.rows });
}));

// PUT /shipper/:id   (sửa thông tin, giới hạn số đơn, hoặc khóa nhận đơn bằng trangThai = NGHI)
// body: { hoTen?, sdt?, bienSo?, khuVucPhuTrach?, soDonToiDa?, trangThai? }
// Hạ soDonToiDa hay chuyển NGHI không ảnh hưởng các đơn shipper đang cầm, chỉ chặn gán đơn mới.
router.put('/:id', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id)) throw loi(400, 'Mã shipper không hợp lệ');
  const tt = docDuLieuShipper(req.body || {}, false);
  if (!Object.keys(tt).length) throw loi(400, 'Không có trường nào để sửa');

  await trongGiaoDich(async (client) => {
    const s = (await client.query(
      'SELECT id, nguoi_dung_id FROM shipper WHERE id = $1 FOR UPDATE', [id])).rows[0];
    if (!s) throw loi(404, 'Không tìm thấy shipper');
    await kiemTraKhuVuc(client, tt.khuVucPhuTrach);
    await kiemTraTrungSdt(client, tt.sdt, s.nguoi_dung_id);

    await client.query(
      `UPDATE nguoi_dung SET ho_ten = COALESCE($2, ho_ten), sdt = COALESCE($3, sdt) WHERE id = $1`,
      [s.nguoi_dung_id, tt.hoTen ?? null, tt.sdt ?? null]);
    await client.query(
      `UPDATE shipper
          SET bien_so = COALESCE($2, bien_so),
              khu_vuc_phu_trach = COALESCE($3, khu_vuc_phu_trach),
              so_don_toi_da = COALESCE($4, so_don_toi_da),
              trang_thai = COALESCE($5, trang_thai)
        WHERE id = $1`,
      [id, tt.bienSo ?? null, tt.khuVucPhuTrach ?? null, tt.soDonToiDa ?? null, tt.trangThai ?? null]);
  });

  res.json((await truyVan(`${SELECT_SHIPPER} WHERE s.id = $1`, [id])).rows[0]);
}));

// POST /shipper/:id/giay-to   body: { loai: CCCD | GPLX | DANG_KY_XE, soGiayTo, anhUrl?, ngayHetHan? }
router.post('/:id/giay-to', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id)) throw loi(400, 'Mã shipper không hợp lệ');
  const { loai, soGiayTo, anhUrl, ngayHetHan } = req.body || {};
  if (!LOAI_GIAY_TO.includes(loai)) throw loi(400, 'loai phải là CCCD, GPLX hoặc DANG_KY_XE', { truong: 'loai' });
  if (typeof soGiayTo !== 'string' || !soGiayTo.trim() || soGiayTo.length > 50)
    throw loi(400, 'Số giấy tờ không hợp lệ', { truong: 'soGiayTo' });
  if (anhUrl != null && (typeof anhUrl !== 'string' || !/^https?:\/\//.test(anhUrl) || anhUrl.length > 500))
    throw loi(400, 'Đường dẫn ảnh không hợp lệ', { truong: 'anhUrl' });
  if (ngayHetHan != null && !ngayHopLe(ngayHetHan))
    throw loi(400, 'ngayHetHan phải có dạng YYYY-MM-DD', { truong: 'ngayHetHan' });

  const s = (await truyVan('SELECT id FROM shipper WHERE id = $1', [id])).rows[0];
  if (!s) throw loi(404, 'Không tìm thấy shipper');
  const r = await truyVan(
    `INSERT INTO giay_to_shipper (shipper_id, loai, so_giay_to, anh_url, ngay_het_han)
     VALUES ($1, $2, $3, $4, $5) RETURNING id, loai, so_giay_to, anh_url, ngay_het_han`,
    [id, loai, soGiayTo.trim(), anhUrl || null, ngayHetHan || null]);
  res.status(201).json(r.rows[0]);
}));

module.exports = router;
