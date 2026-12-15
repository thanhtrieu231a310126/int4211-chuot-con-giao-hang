// Tiện ích ngày tháng dùng chung. Nghiệp vụ tính theo ngày ở Việt Nam (UTC+7),
// còn máy chủ Render chạy giờ UTC, nên không dùng new Date().toDateString() trực tiếp.

// Chuỗi 'YYYY-MM-DD' có phải ngày có thật không (loại 2026-02-30)
function ngayHopLe(s) {
  if (typeof s !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(s)) return false;
  const d = new Date(`${s}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === s;
}

// Ngày hôm nay theo giờ Việt Nam, dạng 'YYYY-MM-DD'
function homNayVN() {
  return new Date(Date.now() + 7 * 3600 * 1000).toISOString().slice(0, 10);
}

// Cộng / trừ số ngày cho chuỗi 'YYYY-MM-DD'
function congNgay(s, soNgay) {
  const d = new Date(`${s}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + soNgay);
  return d.toISOString().slice(0, 10);
}

module.exports = { ngayHopLe, homNayVN, congNgay };
