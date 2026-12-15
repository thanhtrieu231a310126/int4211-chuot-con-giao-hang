const { test } = require('node:test');
const assert = require('node:assert/strict');
const { request, token } = require('./support');
const { setupOrders } = require('./orders-db');

const pg = setupOrders();
const auth = token('DIEU_PHOI');
const list = (filters = {}) => request('/don-giao?' + new URLSearchParams(filters), 200, { auth });
const cancel = (id, status) => request('/don-giao/' + id + '/trang-thai', status, {
  auth, method: 'PATCH', body: { trangThai: 'DA_HUY' },
});

function seed() {
  return pg.exec(`
    INSERT INTO don_giao (id, trang_thai, shipper_id, phuong_xa, han_giao) VALUES
      (1,'DA_GAN',11,'Bến Thành','2026-01-02'),
      (2,'DA_GAN',11,'Tân Định','2026-01-01'),
      (3,'DA_GAN',12,'Bến Thành','2026-01-02'),
      (4,'CHUA_GAN',NULL,'Bến Thành',NULL);
  `);
}

test('ORD-01: sắp theo hạn, mã đơn và hiển thị người giao', async () => {
  await seed();
  const rows = await list();
  assert.deepEqual(rows.map(row => row.id), [2, 1, 3, 4]);
  assert.deepEqual(rows.map(row => row.ten_shipper), ['An', 'An', 'Bình', null]);
  assert.equal(rows[0].trong_luong, '1.5');
  assert.equal(rows[0].tien_cod, '150000');
});

test('ORD-02: lọc riêng và kết hợp ba điều kiện', async () => {
  await seed();
  for (const [filters, expected] of [
    [{ trangThai: 'DA_GAN' }, [2, 1, 3]],
    [{ phuongXa: 'Bến Thành' }, [1, 3, 4]],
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
  await pg.exec("INSERT INTO don_giao (id,trang_thai) SELECT i,'CHUA_GAN' FROM generate_series(501,1,-1) i");
  assert.deepEqual((await list()).map(row => row.id), Array.from({ length: 500 }, (_, i) => i + 1));
});

test('ORD-05: hủy đơn chưa gán và ghi lịch sử', async () => {
  await seed();
  await cancel(4, 200);
  const rows = await list({ trangThai: 'DA_HUY' });
  assert.deepEqual(rows.map(row => row.id), [4]);
  assert.equal(rows[0].shipper_id, null);
  const history = await pg.query('SELECT don_id, trang_thai, nguoi_cap_nhat FROM lich_su_trang_thai');
  assert.deepEqual(history.rows, [{ don_id: 4, trang_thai: 'DA_HUY', nguoi_cap_nhat: 1 }]);
});

test('ORD-06: từ chối hủy đơn đã gán', async () => {
  await seed();
  const error = await cancel(1, 409);
  assert.deepEqual([error.tu, error.den, error.duocPhep], ['DA_GAN', 'DA_HUY', []]);
  assert.equal((await list({ shipper: 11 })).find(row => row.id === 1).trang_thai, 'DA_GAN');
  assert.deepEqual((await pg.query('SELECT * FROM lich_su_trang_thai')).rows, []);
});
