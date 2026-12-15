const { test } = require('node:test');
const assert = require('node:assert/strict');
const { request, token } = require('./support');
const { setupOrders, seedOrders } = require('./orders-db');

const pg = setupOrders();
const auth = token('DIEU_PHOI');
const list = (filters = {}) => request('/don-giao?' + new URLSearchParams(filters), 200, { auth });
const cancel = (id, status, ghiChu) => request('/don-giao/' + id + '/trang-thai', status, {
  auth, method: 'PATCH', body: { trangThai: 'DA_HUY', ghiChu },
});

function seed() {
  return seedOrders(pg, [
    { id: 1, status: 'DA_GAN', shipper: 11 },
    { id: 2, status: 'DA_GAN', shipper: 11, area: 2, due: '2026-01-01' },
    { id: 3, status: 'DA_GAN', shipper: 12 },
    { id: 4, due: '2026-01-03' },
  ]);
}

test('ORD-01: sắp theo hạn, mã đơn và hiển thị người giao', async () => {
  await seed();
  const rows = await list();
  assert.deepEqual(rows.map(row => row.id), [2, 1, 3, 4]);
  assert.deepEqual(rows.map(row => row.ten_shipper), ['An', 'An', 'Bình', null]);
  assert.equal(rows[0].trong_luong, '1.50');
  assert.equal(rows[0].tien_cod, '150000.00');
});

test('ORD-02: lọc riêng và kết hợp ba điều kiện', async () => {
  await seed();
  for (const [filters, expected] of [
    [{ trangThai: 'DA_GAN' }, [2, 1, 3]],
    [{ phuongXa: 'Bến Thành' }, [1, 3, 4]],
    [{ khuVucId: 2 }, [2]],
    [{ shipper: 11 }, [2, 1]],
    [{ trangThai: 'DA_GAN', phuongXa: 'Bến Thành', shipper: 11 }, [1]],
  ]) {
    assert.deepEqual((await list(filters)).map(row => row.id), expected);
  }
});

test('ORD-03: tổ hợp bộ lọc không khớp', async () => {
  await seed();
  assert.deepEqual(await list({ trangThai: 'CHUA_GAN', shipper: 11 }), []);
});

test('ORD-04: giới hạn 500 đơn theo thứ tự ưu tiên', async () => {
  await seedOrders(pg, Array.from({ length: 501 }, (_, i) => ({ id: 501 - i })));
  assert.deepEqual((await list()).map(row => row.id), Array.from({ length: 500 }, (_, i) => i + 1));
});

test('ORD-05: hủy đơn chưa gán và lưu lý do', async () => {
  await seed();
  await cancel(4, 200, 'Khách đổi ý');
  const rows = await list({ trangThai: 'DA_HUY' });
  assert.deepEqual(rows.map(row => row.id), [4]);
  assert.equal(rows[0].shipper_id, null);
  const history = await pg.query('SELECT don_id, trang_thai, nguoi_cap_nhat, ghi_chu FROM lich_su_trang_thai');
  assert.deepEqual(history.rows, [
    { don_id: 4, trang_thai: 'DA_HUY', nguoi_cap_nhat: 3, ghi_chu: 'Khách đổi ý' },
  ]);
});

test('ORD-06: hủy đơn đã gán trước khi lấy hàng và giải phóng tải', async () => {
  await seed();
  const load = async () => (await request('/shipper', 200, { auth })).find(s => s.id === 11).so_don_dang_cam;
  assert.equal(await load(), 2);
  assert.equal((await cancel(1, 200, 'Khách đổi ý')).trang_thai, 'DA_HUY');
  assert.equal(await load(), 1);
});

test('ORD-07: thiếu lý do hủy trả 400 và giữ nguyên đơn', async () => {
  await seed();
  const before = await list();
  for (const id of [1, 4]) {
    for (const reason of [undefined, '', '   ']) {
      assert.equal((await cancel(id, 400, reason)).loi, 'Hủy đơn phải ghi lý do vào ghiChu');
    }
  }
  assert.deepEqual(await list(), before);
  assert.deepEqual((await pg.query('SELECT * FROM lich_su_trang_thai')).rows, []);
});

test('ORD-08: từ chối hủy đơn đã lấy hàng dù có lý do', async () => {
  await seedOrders(pg, [{ id: 1, status: 'DA_LAY_HANG', shipper: 11 }]);
  const error = await cancel(1, 409, 'Khách đổi ý');
  assert.deepEqual([error.tu, error.den, error.duocPhep], ['DA_LAY_HANG', 'DA_HUY', []]);
  assert.equal((await list({ shipper: 11 }))[0].trang_thai, 'DA_LAY_HANG');
  assert.deepEqual((await pg.query('SELECT * FROM lich_su_trang_thai')).rows, []);
});
