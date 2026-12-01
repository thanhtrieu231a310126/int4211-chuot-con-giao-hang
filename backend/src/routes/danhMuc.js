const express = require('express');
const { truyVan } = require('../db');
const { xacThuc } = require('../middleware/auth');
const { boc } = require('../loi');

const router = express.Router();

// Mã trạng thái cố định trong CHECK của CSDL, kèm tên hiển thị cho app
const TRANG_THAI_DON = [
  { ma: 'CHUA_GAN', ten: 'Chưa gán' },
  { ma: 'DA_GAN', ten: 'Đã gán' },
  { ma: 'DA_LAY_HANG', ten: 'Đã lấy hàng' },
  { ma: 'DANG_GIAO', ten: 'Đang giao' },
  { ma: 'THANH_CONG', ten: 'Giao thành công' },
  { ma: 'THAT_BAI', ten: 'Giao thất bại' },
  { ma: 'CHO_GIAO_LAI', ten: 'Chờ giao lại' },
  { ma: 'DA_HOAN_TRA', ten: 'Đã hoàn trả' },
  { ma: 'DA_HUY', ten: 'Đã hủy' },
];

const TRANG_THAI_SHIPPER = [
  { ma: 'RANH', ten: 'Rảnh' },
  { ma: 'BAN', ten: 'Bận' },
  { ma: 'NGHI', ten: 'Nghỉ' },
];

// GET /danh-muc   (gom mọi danh mục vào một chỗ: giảng viên xem nhanh, app dùng cho ô chọn và bộ lọc)
router.get('/', xacThuc, boc(async (req, res) => {
  const [lyDo, khuVuc] = await Promise.all([
    truyVan('SELECT id, ma, mo_ta FROM ly_do_that_bai ORDER BY id'),
    truyVan('SELECT id, ten, phuong_xa FROM khu_vuc ORDER BY id'),
  ]);
  res.json({
    trangThaiDon: TRANG_THAI_DON,
    trangThaiShipper: TRANG_THAI_SHIPPER,
    lyDoThatBai: lyDo.rows,
    khuVuc: khuVuc.rows,
  });
}));

module.exports = router;
