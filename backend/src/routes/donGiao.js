const express = require('express');
const { truyVan, trongGiaoDich } = require('../db');
const { xacThuc, choPhep, DIEU_HANH } = require('../middleware/auth');
const { loi, boc } = require('../loi');
const { linkCongKhai } = require('./upload');

const router = express.Router();

// Các trạng thái được tính là shipper "đang cầm" đơn
const DANG_CAM = ['DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO'];

// Còn được sửa thông tin đơn khi shipper chưa lấy hàng (UC-02)
const DUOC_SUA = ['CHUA_GAN', 'DA_GAN', 'CHO_GIAO_LAI'];

// Câu SELECT chung cho một đơn: kèm phường/xã (từ bảng khu_vuc) và tên shipper.
// App Admin và app Shipper đều đọc trường phuong_xa, nên mọi API trả đơn dùng chung câu này.
const SELECT_DON = `
  SELECT d.*, k.phuong_xa, k.ten AS ten_khu_vuc, n.ho_ten AS ten_shipper
    FROM don_giao d
    JOIN khu_vuc k ON k.id = d.khu_vuc_id
    LEFT JOIN shipper s ON s.id = d.shipper_id
    LEFT JOIN nguoi_dung n ON n.id = s.nguoi_dung_id`;

// Đọc lại một đơn theo id (dùng sau khi thêm / sửa / đổi trạng thái để trả về đủ trường)
async function layDon(client, donId) {
  return (await client.query(`${SELECT_DON} WHERE d.id = $1`, [donId])).rows[0];
}

// GET /don-giao?trangThai=&phuongXa=&khuVucId=&shipper=&tuKg=&denKg=   (bộ lọc cho bàn điều phối)
router.get('/', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const { trangThai, phuongXa, khuVucId, shipper, tuKg, denKg } = req.query;
  if ([khuVucId, shipper].some((v) => v && !Number.isInteger(Number(v))))
    throw loi(400, 'khuVucId và shipper phải là số nguyên');

  const dieuKien = [];
  const thamSo = [];
  // Mỗi bộ lọc thêm một điều kiện, giá trị đi vào tham số $n, không nối chuỗi
  const them = (giaTri, bieuThuc) => {
    thamSo.push(giaTri);
    dieuKien.push(bieuThuc.replace('?', `$${thamSo.length}`));
  };

  if (trangThai) them(trangThai, 'd.trang_thai = ?');
  if (phuongXa) them(phuongXa, 'k.phuong_xa = ?');
  if (khuVucId) them(Number(khuVucId), 'd.khu_vuc_id = ?');
  if (shipper) them(Number(shipper), 'd.shipper_id = ?');
  // Lọc trọng lượng ở máy chủ (trước đây app lọc tại chỗ)
  for (const [ten, giaTri, bieuThuc] of [['tuKg', tuKg, 'd.trong_luong >= ?'], ['denKg', denKg, 'd.trong_luong <= ?']]) {
    if (giaTri === undefined || giaTri === '') continue;
    const so = Number(giaTri);
    if (!Number.isFinite(so) || so < 0) throw loi(400, `${ten} phải là số không âm`);
    them(so, bieuThuc);
  }

  const where = dieuKien.length ? 'WHERE ' + dieuKien.join(' AND ') : '';
  const r = await truyVan(
    `${SELECT_DON}
     ${where}
     ORDER BY d.han_giao NULLS LAST, d.id
     LIMIT 500`,
    thamSo);
  res.json(r.rows);
}));

// GET /don-giao/:id   (chi tiết đơn kèm toàn bộ lịch sử trạng thái, cũ nhất trước)
// Điều phối xem mọi đơn; shipper chỉ xem đơn đang gán cho mình.
router.get('/:id', xacThuc, choPhep(...DIEU_HANH, 'SHIPPER'), boc(async (req, res) => {
  const donId = Number(req.params.id);
  if (!Number.isInteger(donId)) throw loi(400, 'Mã đơn không hợp lệ');

  const d = (await truyVan(
    `SELECT d.*, k.phuong_xa, k.ten AS ten_khu_vuc,
            n.ho_ten AS ten_shipper, n.sdt AS sdt_shipper, s.nguoi_dung_id
       FROM don_giao d
       JOIN khu_vuc k ON k.id = d.khu_vuc_id
       LEFT JOIN shipper s ON s.id = d.shipper_id
       LEFT JOIN nguoi_dung n ON n.id = s.nguoi_dung_id
      WHERE d.id = $1`,
    [donId])).rows[0];
  if (!d) throw loi(404, 'Không tìm thấy đơn');
  if (req.nguoiDung.vaiTro === 'SHIPPER' && d.nguoi_dung_id !== req.nguoiDung.id)
    throw loi(403, 'Đơn này không được gán cho bạn');

  const lichSu = await truyVan(
    `SELECT l.id, l.trang_thai, l.thoi_diem, l.ghi_chu, l.anh_url, l.ly_do_id, ld.mo_ta AS ly_do,
            l.nguoi_cap_nhat, n.ho_ten AS ten_nguoi_cap_nhat, n.vai_tro
       FROM lich_su_trang_thai l
       JOIN nguoi_dung n ON n.id = l.nguoi_cap_nhat
       LEFT JOIN ly_do_that_bai ld ON ld.id = l.ly_do_id
      WHERE l.don_id = $1
      ORDER BY l.thoi_diem, l.id`,
    [donId]);

  const { nguoi_dung_id, ...don } = d;
  res.json({ ...don, lichSu: lichSu.rows });
}));

// ===== Kiểm tra dữ liệu đơn (dùng chung cho tạo và sửa) =====
// Trả về { tenCot: giaTri } chỉ gồm các trường có gửi lên. batBuoc = true khi tạo đơn mới.
// Lỗi kèm { truong } để app biết ô nào cần sửa.
function docDuLieuDon(body, batBuoc) {
  const cot = {};
  const chuoi = (ten, tenCot, toiDa, buoc) => {
    const v = body[ten];
    if (v === undefined || v === null || v === '') {
      if (buoc) throw loi(400, `Thiếu ${ten}`, { truong: ten });
      if (v === null || v === '') cot[tenCot] = null;   // gửi rỗng = xóa trường không bắt buộc
      return;
    }
    if (typeof v !== 'string' || !v.trim() || v.length > toiDa)
      throw loi(400, `${ten} không hợp lệ (chuỗi, tối đa ${toiDa} ký tự)`, { truong: ten });
    cot[tenCot] = v.trim();
  };
  const so = (ten, tenCot, kiemTra, thongBao) => {
    const v = body[ten];
    if (v === undefined) {
      if (batBuoc) throw loi(400, `Thiếu ${ten}`, { truong: ten });
      return;
    }
    const n = Number(v);
    if (v === null || v === '' || !Number.isFinite(n) || !kiemTra(n)) throw loi(400, thongBao, { truong: ten });
    cot[tenCot] = n;
  };

  chuoi('nguoiNhan', 'nguoi_nhan', 100, batBuoc);
  chuoi('sdtNhan', 'sdt_nhan', 20, batBuoc);
  chuoi('diaChi', 'dia_chi', 300, batBuoc);
  chuoi('nguoiGui', 'nguoi_gui', 100, false);
  chuoi('diaChiLay', 'dia_chi_lay', 300, false);
  chuoi('ghiChu', 'ghi_chu', 500, false);
  if (cot.sdt_nhan && !/^0\d{9,10}$/.test(cot.sdt_nhan))
    throw loi(400, 'Số điện thoại người nhận phải gồm 10–11 chữ số, bắt đầu bằng 0', { truong: 'sdtNhan' });

  so('khuVucId', 'khu_vuc_id', Number.isInteger, 'khuVucId phải là mã khu vực (số nguyên)');
  so('trongLuong', 'trong_luong', (n) => n > 0 && n <= 1000, 'Trọng lượng phải lớn hơn 0 và không quá 1000 kg');
  so('tienCod', 'tien_cod', (n) => n >= 0 && n <= 1e9, 'Tiền COD phải từ 0 trở lên');

  if (body.hanGiao !== undefined) {
    const t = new Date(body.hanGiao);
    if (typeof body.hanGiao !== 'string' || Number.isNaN(t.getTime()))
      throw loi(400, 'hanGiao phải là thời điểm dạng ISO, ví dụ 2026-12-20T17:00:00+07:00', { truong: 'hanGiao' });
    cot.han_giao = t.toISOString();
  } else if (batBuoc) {
    throw loi(400, 'Thiếu hanGiao', { truong: 'hanGiao' });
  }
  return cot;
}

// Khu vực phải có trong danh mục (UC-02 bước 2)
async function kiemTraKhuVuc(client, khuVucId) {
  if (khuVucId === undefined) return;
  const k = (await client.query('SELECT id FROM khu_vuc WHERE id = $1', [khuVucId])).rows[0];
  if (!k) throw loi(400, 'Khu vực không có trong danh mục', { truong: 'khuVucId' });
}

// POST /don-giao   (điều phối tạo đơn mới, luôn ở trạng thái Chưa gán)
// body: { nguoiNhan, sdtNhan, diaChi, khuVucId, trongLuong, tienCod, hanGiao, nguoiGui?, diaChiLay?, ghiChu?, maVanDon? }
router.post('/', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const body = req.body || {};
  const cot = docDuLieuDon(body, true);
  if (new Date(cot.han_giao) < new Date()) throw loi(400, 'Hạn giao đã qua', { truong: 'hanGiao' });

  const { maVanDon } = body;
  if (maVanDon !== undefined && (typeof maVanDon !== 'string' || !/^[A-Za-z0-9_-]{4,50}$/.test(maVanDon)))
    throw loi(400, 'Mã vận đơn chỉ gồm chữ, số, gạch, 4–50 ký tự', { truong: 'maVanDon' });

  const don = await trongGiaoDich(async (client) => {
    await kiemTraKhuVuc(client, cot.khu_vuc_id);
    if (maVanDon) {
      const trung = (await client.query('SELECT 1 FROM don_giao WHERE ma_van_don = $1', [maVanDon])).rows[0];
      if (trung) throw loi(409, 'Mã vận đơn đã tồn tại', { truong: 'maVanDon' });
    }

    // 1. Thêm đơn (trạng thái lấy mặc định CHUA_GAN của CSDL).
    //    Chưa có mã vận đơn thì đặt tạm, bước 2 đổi thành mã thật khi đã biết id.
    const tenCot = Object.keys(cot);
    const r = await client.query(
      `INSERT INTO don_giao (ma_van_don, ${tenCot.join(', ')})
       VALUES ($1, ${tenCot.map((_, i) => `$${i + 2}`).join(', ')})
       RETURNING id`,
      [maVanDon || `TAM-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`, ...Object.values(cot)]);
    const donId = r.rows[0].id;

    // 2. Mã vận đơn tự sinh cùng kiểu dữ liệu mẫu: VD + yyyyMMdd (giờ Việt Nam) + id
    if (!maVanDon)
      await client.query(
        `UPDATE don_giao
            SET ma_van_don = 'VD' || to_char(now() AT TIME ZONE 'Asia/Ho_Chi_Minh', 'YYYYMMDD') || lpad(id::text, 4, '0')
          WHERE id = $1`,
        [donId]);

    // 3. Dòng lịch sử đầu tiên
    await client.query(
      `INSERT INTO lich_su_trang_thai (don_id, trang_thai, nguoi_cap_nhat, ghi_chu)
       VALUES ($1, 'CHUA_GAN', $2, 'Tạo đơn')`,
      [donId, req.nguoiDung.id]);

    return layDon(client, donId);
  });

  res.status(201).json(don);
}));

// PUT /don-giao/:id   (điều phối sửa thông tin đơn khi shipper chưa lấy hàng)
// Gửi trường nào sửa trường đó. Không sửa trạng thái, shipper hay mã vận đơn ở đây.
router.put('/:id', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const donId = Number(req.params.id);
  if (!Number.isInteger(donId)) throw loi(400, 'Mã đơn không hợp lệ');
  const cot = docDuLieuDon(req.body || {}, false);
  if (!Object.keys(cot).length) throw loi(400, 'Không có trường nào để sửa');
  // Gửi rỗng chỉ xóa được trường không bắt buộc
  for (const [tenCot, ten] of [['nguoi_nhan', 'nguoiNhan'], ['sdt_nhan', 'sdtNhan'], ['dia_chi', 'diaChi']])
    if (cot[tenCot] === null) throw loi(400, `Không được để trống ${ten}`, { truong: ten });

  const don = await trongGiaoDich(async (client) => {
    const d = (await client.query(
      'SELECT id, trang_thai FROM don_giao WHERE id = $1 FOR UPDATE', [donId])).rows[0];
    if (!d) throw loi(404, 'Không tìm thấy đơn');
    if (!DUOC_SUA.includes(d.trang_thai))
      throw loi(409, 'Shipper đã lấy hàng hoặc đơn đã kết thúc, không sửa được', { trangThai: d.trang_thai });
    await kiemTraKhuVuc(client, cot.khu_vuc_id);

    const tenCot = Object.keys(cot);
    await client.query(
      `UPDATE don_giao SET ${tenCot.map((c, i) => `${c} = $${i + 2}`).join(', ')} WHERE id = $1`,
      [donId, ...Object.values(cot)]);
    return layDon(client, donId);
  });

  res.json(don);
}));

// PATCH /don-giao/:id/gan-shipper   body: { shipperId }
// Điểm nhấn của đề: máy chủ chặn gán vượt so_don_toi_da, mọi bước nằm trong một transaction.
router.patch('/:id/gan-shipper', xacThuc, choPhep(...DIEU_HANH), boc(async (req, res) => {
  const donId = Number(req.params.id);
  const shipperId = Number(req.body.shipperId);
  if (!Number.isInteger(donId) || !Number.isInteger(shipperId))
    return res.status(400).json({ loi: 'Mã đơn hoặc mã shipper không hợp lệ' });

  const don = await trongGiaoDich(async (client) => {
    // 1. Khóa dòng shipper (FOR UPDATE). Hai yêu cầu gán cùng lúc cho một shipper
    //    phải xếp hàng chờ nhau, nên không thể cùng đếm ra "còn chỗ" rồi vượt giới hạn.
    const s = (await client.query(
      'SELECT id, trang_thai, so_don_toi_da FROM shipper WHERE id = $1 FOR UPDATE',
      [shipperId])).rows[0];
    if (!s) throw loi(404, 'Không tìm thấy shipper');
    if (s.trang_thai === 'NGHI') throw loi(409, 'Shipper đang nghỉ, không thể nhận đơn');

    // 2. Khóa dòng đơn và kiểm tra đơn còn được gán không
    const d = (await client.query(
      'SELECT id, trang_thai FROM don_giao WHERE id = $1 FOR UPDATE',
      [donId])).rows[0];
    if (!d) throw loi(404, 'Không tìm thấy đơn');
    if (!['CHUA_GAN', 'CHO_GIAO_LAI'].includes(d.trang_thai))
      throw loi(409, 'Đơn không ở trạng thái chờ gán', { trangThai: d.trang_thai });

    // 3. Đếm số đơn shipper đang cầm và so với giới hạn
    const dangCam = Number((await client.query(
      'SELECT COUNT(*) FROM don_giao WHERE shipper_id = $1 AND trang_thai = ANY($2)',
      [shipperId, DANG_CAM])).rows[0].count);
    if (dangCam >= s.so_don_toi_da)
      throw loi(409, 'Shipper đã đủ số đơn tối đa', { dangCam, toiDa: s.so_don_toi_da });

    // 4. Gán đơn
    await client.query(
      `UPDATE don_giao SET shipper_id = $1, trang_thai = 'DA_GAN' WHERE id = $2`,
      [shipperId, donId]);

    // 5. Ghi lịch sử: chỉ INSERT dòng mới, không sửa dòng cũ
    await client.query(
      `INSERT INTO lich_su_trang_thai (don_id, trang_thai, nguoi_cap_nhat, ghi_chu)
       VALUES ($1, 'DA_GAN', $2, $3)`,
      [donId, req.nguoiDung.id, `Gán cho shipper #${shipperId}`]);

    return layDon(client, donId);
  });

  res.json(don);
}));

// Bảng chuyển trạng thái hợp lệ theo vai trò: trạng thái hiện tại -> các trạng thái được chuyển tới
const CHUYEN_TRANG_THAI = {
  SHIPPER: {
    DA_GAN: ['DA_LAY_HANG'],
    DA_LAY_HANG: ['DANG_GIAO'],
    DANG_GIAO: ['THANH_CONG', 'THAT_BAI'],
  },
  DIEU_PHOI: {
    THAT_BAI: ['CHO_GIAO_LAI', 'DA_HOAN_TRA'],   // xử lý đơn giao thất bại
    CHUA_GAN: ['DA_HUY'],
    DA_GAN: ['DA_HUY'],   // hủy khi shipper chưa lấy hàng; đơn DA_HUY không còn tính vào số đơn đang cầm
  },
};

// PATCH /don-giao/:id/trang-thai   body: { trangThai, lyDoId?, ghiChu?, anhUrl? }
// Shipper cập nhật tiến trình giao; điều phối xử lý đơn thất bại hoặc hủy đơn.
router.patch('/:id/trang-thai', xacThuc, choPhep('SHIPPER', ...DIEU_HANH), boc(async (req, res) => {
  const donId = Number(req.params.id);
  const { trangThai, lyDoId, ghiChu, anhUrl } = req.body;
  if (!Number.isInteger(donId)) throw loi(400, 'Mã đơn không hợp lệ');
  if (typeof trangThai !== 'string' || !trangThai) throw loi(400, 'Thiếu trạng thái mới');
  if (ghiChu != null && (typeof ghiChu !== 'string' || ghiChu.length > 500))
    throw loi(400, 'Ghi chú không hợp lệ (tối đa 500 ký tự)');
  if (anhUrl != null && (typeof anhUrl !== 'string' || !/^https?:\/\//.test(anhUrl)))
    throw loi(400, 'Đường dẫn ảnh không hợp lệ');
  // Đã cấu hình Supabase thì ảnh bằng chứng phải là ảnh đã upload qua POST /upload/anh,
  // không nhận link ảnh lấy từ chỗ khác
  if (anhUrl && process.env.SUPABASE_URL && !anhUrl.startsWith(linkCongKhai('')))
    throw loi(400, 'Ảnh bằng chứng phải tải lên qua POST /upload/anh');

  const vaiTro = req.nguoiDung.vaiTro;

  const don = await trongGiaoDich(async (client) => {
    // 1. Khóa dòng đơn để hai lần cập nhật cùng lúc không đè lên nhau
    const d = (await client.query(
      `SELECT d.id, d.trang_thai, d.shipper_id, s.nguoi_dung_id
         FROM don_giao d
         LEFT JOIN shipper s ON s.id = d.shipper_id
        WHERE d.id = $1
          FOR UPDATE OF d`,
      [donId])).rows[0];
    if (!d) throw loi(404, 'Không tìm thấy đơn');

    // 2. Shipper chỉ được cập nhật đơn của chính mình (lấy từ token, không tin app gửi lên)
    if (vaiTro === 'SHIPPER' && d.nguoi_dung_id !== req.nguoiDung.id)
      throw loi(403, 'Đơn này không được gán cho bạn');

    // 3. Kiểm tra bước chuyển có nằm trong bảng hợp lệ không
    //    Quản lý dùng chung bảng của điều phối
    const bang = CHUYEN_TRANG_THAI[vaiTro === 'SHIPPER' ? 'SHIPPER' : 'DIEU_PHOI'];
    const duocPhep = bang[d.trang_thai] || [];
    if (!duocPhep.includes(trangThai))
      throw loi(409, 'Không thể chuyển trạng thái', { tu: d.trang_thai, den: trangThai, duocPhep });

    // 4. Kết thúc giao (thành công hoặc thất bại) thì bắt buộc có ảnh bằng chứng (BR-07).
    //    Kiểm tra sau bước 3 để lỗi nhảy cóc vẫn trả 409 như cũ.
    if (['THANH_CONG', 'THAT_BAI'].includes(trangThai) && !anhUrl)
      throw loi(400, 'Phải kèm ảnh bằng chứng (anhUrl) khi giao thành công hoặc thất bại');

    // 5. Hủy đơn phải ghi lý do (UC-02)
    if (trangThai === 'DA_HUY' && !(ghiChu && ghiChu.trim()))
      throw loi(400, 'Hủy đơn phải ghi lý do vào ghiChu');

    // 6. Giao thất bại thì bắt buộc chọn lý do trong danh mục chuẩn
    let ghiChuLichSu = ghiChu || null;
    let lyDoLichSu = null;
    if (trangThai === 'THAT_BAI') {
      if (!Number.isInteger(lyDoId)) throw loi(400, 'Giao thất bại phải chọn lý do');
      const ld = (await client.query(
        'SELECT id, ma, mo_ta FROM ly_do_that_bai WHERE id = $1', [lyDoId])).rows[0];
      if (!ld) throw loi(400, 'Lý do thất bại không tồn tại');
      lyDoLichSu = ld.id;
      ghiChuLichSu = `[${ld.ma}] ${ld.mo_ta}` + (ghiChu ? ` - ${ghiChu}` : '');
    }

    // 7. Cập nhật đơn. Chờ giao lại thì bỏ shipper cũ để điều phối gán lại từ đầu
    await client.query(
      `UPDATE don_giao
          SET trang_thai = $1,
              shipper_id = CASE WHEN $3 THEN NULL ELSE shipper_id END
        WHERE id = $2`,
      [trangThai, donId, trangThai === 'CHO_GIAO_LAI']);

    // 8. Ghi lịch sử: chỉ INSERT dòng mới, không sửa dòng cũ
    await client.query(
      `INSERT INTO lich_su_trang_thai (don_id, trang_thai, nguoi_cap_nhat, ly_do_id, ghi_chu, anh_url)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [donId, trangThai, req.nguoiDung.id, lyDoLichSu, ghiChuLichSu, anhUrl || null]);

    return layDon(client, donId);
  });

  res.json(don);
}));

module.exports = router;
