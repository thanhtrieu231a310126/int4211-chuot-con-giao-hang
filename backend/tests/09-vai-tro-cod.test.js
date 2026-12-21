const { test } = require('node:test');
const assert = require('node:assert/strict');
const { setupOrders, seedOrders } = require('./orders-db');
const { request, token } = require('./support');

const pg = setupOrders();
const shipper = token('SHIPPER');        // id 1 = shipper 11
const dieuPhoi = token('DIEU_PHOI');
const quanLy = token('QUAN_LY');

// Đơn thành công của shipper 11: ghi lịch sử THANH_CONG vào ngày chỉ định (giờ Việt Nam)
async function thanhCong(id, ngay, cod) {
  await seedOrders(pg, [{ id, status: 'THANH_CONG', shipper: 11 }]);
  await pg.query('UPDATE don_giao SET tien_cod = $2 WHERE id = $1', [id, cod]);
  await pg.query(
    `INSERT INTO lich_su_trang_thai (don_id, trang_thai, thoi_diem, nguoi_cap_nhat)
     VALUES ($1, 'THANH_CONG', ($2 || ' 10:00:00+07')::timestamptz, 1)`, [id, ngay]);
}

async function phieu(ngay, tong, daNop, trangThai) {
  await pg.query(
    `INSERT INTO doi_soat_cod (shipper_id, ngay, tong_cod, da_nop, chenh_lech, trang_thai)
     VALUES (11, $1, $2::numeric, $3::numeric, $3::numeric - $2::numeric, $4)`, [ngay, tong, daNop, trangThai]);
}

test('ROLE-01: điều phối không được quản lý shipper, đối soát, báo cáo', async () => {
  await seedOrders(pg, [{ id: 1 }]);
  const shipperMoi = { email: 'x@example.test', matKhau: '123456', hoTen: 'X', sdt: '0911111111',
    bienSo: '59X1', khuVucPhuTrach: 1 };
  await request('/shipper', 403, { method: 'POST', auth: dieuPhoi, body: shipperMoi });
  await request('/shipper/11', 403, { method: 'PUT', auth: dieuPhoi, body: { trangThai: 'NGHI' } });
  await request('/shipper/11/giay-to', 403, { method: 'POST', auth: dieuPhoi, body: { loai: 'GPLX', soGiayTo: '1' } });
  await request('/doi-soat', 403, { auth: dieuPhoi });
  await request('/doi-soat', 403, { method: 'POST', auth: dieuPhoi, body: { shipperId: 11, ngay: '2026-01-05' } });
  await request('/bao-cao/hieu-suat', 403, { auth: dieuPhoi });
});

test('ROLE-02: điều phối vẫn điều phối đơn và xem được shipper', async () => {
  await seedOrders(pg, [{ id: 1 }]);
  assert.equal((await request('/don-giao', 200, { auth: dieuPhoi })).length, 1);
  assert.equal((await request('/shipper', 200, { auth: dieuPhoi })).length, 2);
  assert.equal((await request('/shipper/11', 200, { auth: dieuPhoi })).id, 11);
});

test('ROLE-03: quản lý làm được việc của điều phối, dùng chung bảng chuyển trạng thái', async () => {
  await seedOrders(pg, [{ id: 1 }, { id: 2 }]);
  assert.equal((await request('/don-giao', 200, { auth: quanLy })).length, 2);
  const don = await request('/don-giao/1/trang-thai', 200, {
    method: 'PATCH', auth: quanLy, body: { trangThai: 'DA_HUY', ghiChu: 'Khách hủy' },
  });
  assert.equal(don.trang_thai, 'DA_HUY');
  const loi = await request('/don-giao/2/trang-thai', 409, {
    method: 'PATCH', auth: quanLy, body: { trangThai: 'THANH_CONG' },
  });
  assert.deepEqual(loi.duocPhep, ['DA_HUY']);
});

test('ROLE-04: quản lý sửa shipper, đối soát và xem báo cáo', async () => {
  await thanhCong(1, '2026-01-05', 200000);
  const sua = await request('/shipper/11', 200, { method: 'PUT', auth: quanLy, body: { trangThai: 'NGHI', soDonToiDa: 3 } });
  assert.deepEqual([sua.trang_thai, sua.so_don_toi_da], ['NGHI', 3]);
  const lap = await request('/doi-soat', 201, { method: 'POST', auth: quanLy, body: { shipperId: 11, ngay: '2026-01-05' } });
  assert.equal(Number(lap.tong_cod), 200000);
  const chot = await request(`/doi-soat/${lap.id}/xac-nhan`, 200, { method: 'POST', auth: quanLy, body: { daNop: 150000 } });
  assert.deepEqual([chot.trang_thai, Number(chot.chenh_lech)], ['CO_CHENH_LECH', -50000]);
  const bc = await request('/bao-cao/hieu-suat?tu=2026-01-01&den=2026-01-10', 200, { auth: quanLy });
  assert.equal(bc.tong.thanh_cong, 1);
});

test('COD-01: COD còn giữ cộng dồn các ngày chưa nộp đủ', async () => {
  await thanhCong(1, '2026-01-01', 100000);   // ngày 1: đã khớp -> 0
  await thanhCong(2, '2026-01-02', 300000);   // ngày 2: nộp thiếu 120.000
  await thanhCong(3, '2026-01-03', 250000);   // ngày 3: chờ đối soát -> giữ cả
  await thanhCong(4, '2026-01-04', 80000);    // ngày 4: chưa có phiếu -> giữ cả
  await phieu('2026-01-01', 100000, 100000, 'DA_KHOP');
  await phieu('2026-01-02', 300000, 180000, 'CO_CHENH_LECH');
  await phieu('2026-01-03', 250000, 0, 'CHO_DOI_SOAT');
  const kq = await request('/shipper/toi/cod/dang-giu', 200, { auth: shipper });
  assert.equal(kq.tongDangGiu, 120000 + 250000 + 80000);
  assert.deepEqual(kq.theoNgay.map(x => [x.ngay, x.con_giu]), [
    ['2026-01-04', 80000], ['2026-01-03', 250000], ['2026-01-02', 120000],
  ]);
  assert.equal(kq.theoNgay[2].trang_thai_phieu, 'CO_CHENH_LECH');
});

test('COD-02: không còn giữ đồng nào thì trả 0 và danh sách rỗng', async () => {
  await thanhCong(1, '2026-01-01', 100000);
  await phieu('2026-01-01', 100000, 120000, 'CO_CHENH_LECH');   // nộp dư không tính là đang giữ
  assert.deepEqual(await request('/shipper/toi/cod/dang-giu', 200, { auth: shipper }),
    { tongDangGiu: 0, soNgay: 0, theoNgay: [] });
});

test('COD-03: COD theo ngày và COD còn giữ chỉ shipper gọi được', async () => {
  await thanhCong(1, '2026-01-05', 200000);
  const ngay = await request('/shipper/toi/cod?ngay=2026-01-05', 200, { auth: shipper });
  assert.deepEqual([ngay.tongCod, ngay.soDon, ngay.daDoiSoat], [200000, 1, false]);
  await request('/shipper/toi/cod/dang-giu', 403, { auth: dieuPhoi });
  await request('/shipper/toi/cod/dang-giu', 403, { auth: quanLy });
});
