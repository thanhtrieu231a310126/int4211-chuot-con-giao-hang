// Tính COD dùng chung cho "COD của tôi" (shipper) và "Đối soát COD" (điều phối).
// COD chỉ tính đơn giao THÀNH CÔNG (BR-09). "Ngày" của một đơn là ngày của lần chuyển
// sang THANH_CONG trong bảng lịch sử, theo giờ Việt Nam.

// Danh sách đơn thành công của một shipper trong một ngày. q là pool hoặc client của transaction.
async function donThanhCongTrongNgay(q, shipperId, ngay) {
  const r = await q.query(
    `SELECT d.id, d.ma_van_don, d.nguoi_nhan, d.dia_chi, k.phuong_xa, d.tien_cod, l.thoi_diem AS luc_giao
       FROM don_giao d
       JOIN khu_vuc k ON k.id = d.khu_vuc_id
       JOIN LATERAL (SELECT max(thoi_diem) AS thoi_diem FROM lich_su_trang_thai
                      WHERE don_id = d.id AND trang_thai = 'THANH_CONG') l ON true
      WHERE d.shipper_id = $1 AND d.trang_thai = 'THANH_CONG'
        AND (l.thoi_diem AT TIME ZONE 'Asia/Ho_Chi_Minh')::date = $2
      ORDER BY l.thoi_diem`,
    [shipperId, ngay]);
  const tongCod = r.rows.reduce((t, d) => t + Number(d.tien_cod), 0);
  return { don: r.rows, tongCod };
}

module.exports = { donThanhCongTrongNgay };
