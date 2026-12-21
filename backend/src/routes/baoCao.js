const express = require('express');
const { truyVan } = require('../db');
const { xacThuc, choPhep } = require('../middleware/auth');
const { loi, boc } = require('../loi');
const { ngayHopLe, homNayVN, congNgay } = require('../ngay');

const router = express.Router();

// GET /bao-cao/hieu-suat?tu=YYYY-MM-DD&den=YYYY-MM-DD   (UC-16, chỉ QUAN_LY, mặc định 7 ngày gần nhất)
// Lấy các đơn có hạn giao trong khoảng ngày (giờ Việt Nam), bỏ đơn đã hủy, tổng hợp theo khu vực.
// Công thức do nhóm tự định nghĩa (đề không ghi rõ), xem docs/PHAN_TICH_NGHIEP_VU.md mục UC-16:
//   - Tỷ lệ thành công = đơn THANH_CONG / (đơn THANH_CONG + đơn giao thất bại).
//     Đơn giao thất bại = đơn đang ở THAT_BAI, CHO_GIAO_LAI hoặc DA_HOAN_TRA.
//   - Thời gian giao TB = từ lần DA_LAY_HANG đầu tiên tới lần THANH_CONG, tính bằng phút.
//   - Đơn trễ hẹn = THANH_CONG sau han_giao, hoặc chưa kết thúc mà đã quá han_giao.
router.get('/hieu-suat', xacThuc, choPhep('QUAN_LY'), boc(async (req, res) => {
  const den = req.query.den || homNayVN();
  const tu = req.query.tu || congNgay(den, -6);
  if (!ngayHopLe(tu) || !ngayHopLe(den)) throw loi(400, 'tu và den phải có dạng YYYY-MM-DD');
  if (tu > den) throw loi(400, 'Khoảng ngày sai: tu lớn hơn den');
  if (congNgay(tu, 92) < den) throw loi(400, 'Khoảng ngày tối đa 92 ngày');

  const r = await truyVan(
    `WITH don AS (
       SELECT d.id, d.khu_vuc_id, d.trang_thai, d.han_giao, d.tien_cod,
              (SELECT min(thoi_diem) FROM lich_su_trang_thai
                WHERE don_id = d.id AND trang_thai = 'DA_LAY_HANG') AS luc_lay,
              (SELECT max(thoi_diem) FROM lich_su_trang_thai
                WHERE don_id = d.id AND trang_thai = 'THANH_CONG') AS luc_xong
         FROM don_giao d
        WHERE (d.han_giao AT TIME ZONE 'Asia/Ho_Chi_Minh')::date BETWEEN $1 AND $2
          AND d.trang_thai <> 'DA_HUY'
     )
     SELECT k.id AS khu_vuc_id, k.ten AS ten_khu_vuc, k.phuong_xa,
            COUNT(don.id)::int AS tong_don,
            COUNT(*) FILTER (WHERE don.trang_thai = 'THANH_CONG')::int AS thanh_cong,
            COUNT(*) FILTER (WHERE don.trang_thai IN ('THAT_BAI', 'CHO_GIAO_LAI', 'DA_HOAN_TRA'))::int AS that_bai,
            COUNT(*) FILTER (WHERE don.trang_thai IN ('CHUA_GAN', 'DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO'))::int AS dang_xu_ly,
            ROUND(AVG(EXTRACT(EPOCH FROM (don.luc_xong - don.luc_lay)) / 60)
                  FILTER (WHERE don.trang_thai = 'THANH_CONG' AND don.luc_lay IS NOT NULL))::int AS thoi_gian_tb_phut,
            COUNT(*) FILTER (WHERE (don.trang_thai = 'THANH_CONG' AND don.luc_xong > don.han_giao)
                                OR (don.trang_thai IN ('CHUA_GAN', 'DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO', 'CHO_GIAO_LAI')
                                    AND don.han_giao < now()))::int AS tre_hen,
            COALESCE(SUM(don.tien_cod) FILTER (WHERE don.trang_thai = 'THANH_CONG'), 0) AS cod_thanh_cong
       FROM khu_vuc k
       LEFT JOIN don ON don.khu_vuc_id = k.id
      GROUP BY k.id
      ORDER BY k.id`,
    [tu, den]);

  // Tỷ lệ tính ở đây để công thức nằm một chỗ; mẫu số 0 thì trả null (app hiện "–") thay vì chia cho 0
  const tyLe = (tc, tb) => (tc + tb ? Math.round((tc / (tc + tb)) * 1000) / 10 : null);
  const theoKhuVuc = r.rows.map((x) => ({
    ...x,
    cod_thanh_cong: Number(x.cod_thanh_cong),
    ty_le_thanh_cong: tyLe(x.thanh_cong, x.that_bai),
  }));

  const cong = (ten) => theoKhuVuc.reduce((t, x) => t + Number(x[ten] || 0), 0);
  // Thời gian TB toàn bộ = trung bình có trọng số theo số đơn thành công của từng khu vực
  const coThoiGian = theoKhuVuc.filter((x) => x.thoi_gian_tb_phut !== null);
  const soDonCoThoiGian = coThoiGian.reduce((t, x) => t + x.thanh_cong, 0);
  const tong = {
    tong_don: cong('tong_don'),
    thanh_cong: cong('thanh_cong'),
    that_bai: cong('that_bai'),
    dang_xu_ly: cong('dang_xu_ly'),
    tre_hen: cong('tre_hen'),
    cod_thanh_cong: cong('cod_thanh_cong'),
    thoi_gian_tb_phut: soDonCoThoiGian
      ? Math.round(coThoiGian.reduce((t, x) => t + x.thoi_gian_tb_phut * x.thanh_cong, 0) / soDonCoThoiGian)
      : null,
  };
  tong.ty_le_thanh_cong = tyLe(tong.thanh_cong, tong.that_bai);

  res.json({ tu, den, tong, theoKhuVuc });
}));

module.exports = router;
