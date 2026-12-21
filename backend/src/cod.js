// Tính COD dùng chung cho "COD của tôi" (shipper) và "Đối soát COD" (điều phối).
// COD chỉ tính đơn giao THÀNH CÔNG (BR-09). "Ngày" của một đơn là ngày của lần chuyển
// sang THANH_CONG trong bảng lịch sử, theo giờ Việt Nam.

// q là đối tượng có hàm query(sql, params): { query: truyVan } hoặc client của transaction.

// Danh sách đơn thành công của một shipper trong một ngày.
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

// COD shipper còn giữ qua mọi ngày, mới nhất trước. Mỗi ngày giao thành công được đối chiếu
// với phiếu đối soát cùng ngày:
//   - chưa có phiếu hoặc phiếu CHO_DOI_SOAT: còn giữ toàn bộ COD ngày đó
//   - phiếu DA_KHOP: đã nộp đủ, còn giữ 0
//   - phiếu CO_CHENH_LECH: còn giữ phần nộp thiếu = COD ngày đó - đã nộp (nộp dư thì 0)
// Chỉ trả những ngày còn giữ > 0.
async function codDangGiu(q, shipperId) {
  const r = await q.query(
    `WITH tc AS (
       SELECT (l.thoi_diem AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS ngay, d.tien_cod
         FROM don_giao d
         JOIN LATERAL (SELECT max(thoi_diem) AS thoi_diem FROM lich_su_trang_thai
                        WHERE don_id = d.id AND trang_thai = 'THANH_CONG') l ON l.thoi_diem IS NOT NULL
        WHERE d.shipper_id = $1 AND d.trang_thai = 'THANH_CONG'
     )
     SELECT tc.ngay::text AS ngay, SUM(tc.tien_cod) AS tong_cod, COUNT(*)::int AS so_don,
            p.id AS phieu_id, p.trang_thai AS trang_thai_phieu, p.da_nop
       FROM tc
       LEFT JOIN doi_soat_cod p ON p.shipper_id = $1 AND p.ngay = tc.ngay
      GROUP BY tc.ngay, p.id, p.trang_thai, p.da_nop
      ORDER BY tc.ngay DESC`,
    [shipperId]);

  const theoNgay = r.rows.map((x) => {
    const tong = Number(x.tong_cod);
    let conGiu = tong;
    if (x.trang_thai_phieu === 'DA_KHOP') conGiu = 0;
    else if (x.trang_thai_phieu === 'CO_CHENH_LECH') conGiu = Math.max(tong - Number(x.da_nop), 0);
    return {
      ngay: x.ngay,
      tong_cod: tong,
      so_don: x.so_don,
      phieu_id: x.phieu_id,
      trang_thai_phieu: x.trang_thai_phieu || null,
      da_nop: x.da_nop === null ? null : Number(x.da_nop),
      con_giu: Math.round(conGiu * 100) / 100,
    };
  }).filter((x) => x.con_giu > 0);

  const tongDangGiu = Math.round(theoNgay.reduce((t, x) => t + x.con_giu, 0) * 100) / 100;
  return { tongDangGiu, soNgay: theoNgay.length, theoNgay };
}

module.exports = { donThanhCongTrongNgay, codDangGiu };
