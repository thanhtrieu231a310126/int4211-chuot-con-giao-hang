const express = require('express');
const crypto = require('crypto');
const multer = require('multer');
const { xacThuc, choPhep } = require('../middleware/auth');
const { loi, boc } = require('../loi');

const router = express.Router();

const BUCKET = 'anh-bang-chung';
const DUOI_ANH = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };

// Giữ ảnh trong bộ nhớ (không ghi đĩa, Render xóa đĩa mỗi lần deploy), tối đa 5 MB, 1 file
const nhanAnh = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 5 * 1024 * 1024, files: 1 },
  fileFilter: (req, file, cb) => cb(null, Boolean(DUOI_ANH[file.mimetype])),
}).single('anh');

// Bọc multer để lỗi quá dung lượng trả về đúng định dạng { loi } của nhóm
function nhanAnhAnToan(req, res, next) {
  nhanAnh(req, res, (err) => {
    if (!err) return next();
    if (err.code === 'LIMIT_FILE_SIZE') return next(loi(400, 'Ảnh vượt quá 5 MB'));
    return next(loi(400, 'Dữ liệu ảnh không hợp lệ, gửi multipart với trường "anh"'));
  });
}

// SUPABASE_URL dán vào Render hay dính khoảng trắng hoặc dấu "/" ở cuối, làm link thành
// "https://xxx.supabase.co//storage/..." và upload báo lỗi. Cắt bỏ trước khi dùng.
function supabaseUrl() {
  return (process.env.SUPABASE_URL || '').trim().replace(/\/+$/, '');
}

// Đường dẫn công khai của ảnh trong bucket (app và trang admin mở trực tiếp được)
function linkCongKhai(duongDan) {
  return `${supabaseUrl()}/storage/v1/object/public/${BUCKET}/${duongDan}`;
}

// POST /upload/anh   multipart/form-data, trường "anh" (jpg/png/webp, tối đa 5 MB)
// Shipper gửi ảnh lên backend, backend dùng service key đẩy lên Supabase Storage rồi trả anhUrl.
// App không giữ key Supabase, nên không ai mở APK ra lấy được key.
router.post('/anh', xacThuc, choPhep('SHIPPER'), nhanAnhAnToan, boc(async (req, res) => {
  if (!req.file) throw loi(400, 'Thiếu ảnh hoặc sai định dạng (chỉ nhận jpg, png, webp)');

  const SUPABASE_URL = supabaseUrl();
  const SUPABASE_SERVICE_KEY = (process.env.SUPABASE_SERVICE_KEY || '').trim();
  if (!SUPABASE_URL || !SUPABASE_SERVICE_KEY) throw loi(503, 'Máy chủ chưa cấu hình lưu trữ ảnh');

  // Tên file do máy chủ đặt: thư mục theo người dùng + thời điểm + chuỗi ngẫu nhiên, không dùng tên app gửi
  const duongDan = `${req.nguoiDung.id}/${Date.now()}-${crypto.randomBytes(6).toString('hex')}.${DUOI_ANH[req.file.mimetype]}`;

  // Key kiểu mới (sb_secret_...) chỉ gửi qua header apikey; key cũ (service_role, dạng JWT) gửi cả Authorization
  const headers = { apikey: SUPABASE_SERVICE_KEY, 'Content-Type': req.file.mimetype, 'x-upsert': 'false' };
  if (!SUPABASE_SERVICE_KEY.startsWith('sb_')) headers.Authorization = `Bearer ${SUPABASE_SERVICE_KEY}`;

  const r = await fetch(`${SUPABASE_URL}/storage/v1/object/${BUCKET}/${duongDan}`, {
    method: 'POST',
    headers,
    body: req.file.buffer,
  });
  if (!r.ok) {
    console.error('[CHUOT_CON] Upload Supabase lỗi', r.status, await r.text());
    throw loi(502, 'Không tải được ảnh lên kho lưu trữ');
  }

  res.json({ anhUrl: linkCongKhai(duongDan) });
}));

module.exports = { router, linkCongKhai, BUCKET };
