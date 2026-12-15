const { test, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const { setupOrders } = require('./orders-db');
const { request, token } = require('./support');

const pg = setupOrders();
const auth = token('DIEU_PHOI');

function assign(id, shipperId, status) {
  return request('/don-giao/' + id + '/gan-shipper', status, {
    method: 'PATCH', auth, body: { shipperId },
  });
}

async function orders() {
  return (await pg.query('SELECT id, trang_thai, shipper_id FROM don_giao ORDER BY id')).rows;
}

afterEach(async t => {
  const history = await pg.query('SELECT don_id, trang_thai FROM lich_su_trang_thai');
  const expected = t.name.startsWith('ASN-01') ? [{ don_id: 2, trang_thai: 'DA_GAN' }] : [];
  assert.deepEqual(history.rows, expected);
});

test('ASN-01: nhận suất cuối và từ chối đơn vượt tải', async () => {
  await pg.exec(`
    INSERT INTO don_giao (id, trang_thai, shipper_id) VALUES
      (1,'DANG_GIAO',11), (2,'CHUA_GAN',NULL), (3,'CHUA_GAN',NULL)
  `);
  const assigned = await assign(2, 11, 200);
  assert.equal(assigned.shipper_id, 11);
  assert.equal(assigned.trang_thai, 'DA_GAN');
  const error = await assign(3, 11, 409);
  assert.deepEqual([error.dangCam, error.toiDa], [2, 2]);
  assert.deepEqual((await orders())[2], { id: 3, trang_thai: 'CHUA_GAN', shipper_id: null });
});

test('ASN-02: mã đơn sai, mã shipper lẻ hoặc thiếu', async () => {
  for (const [id, shipper] of [['abc', 11], [1, 1.5], [1, undefined]]) {
    assert.equal((await assign(id, shipper, 400)).loi, 'Mã đơn hoặc mã shipper không hợp lệ');
  }
});

test('ASN-03: phân biệt đơn và shipper không tồn tại', async () => {
  await pg.exec("INSERT INTO don_giao (id, trang_thai) VALUES (1,'CHUA_GAN')");
  const before = await orders();
  assert.equal((await assign(1, 99, 404)).loi, 'Không tìm thấy shipper');
  assert.equal((await assign(99, 11, 404)).loi, 'Không tìm thấy đơn');
  assert.deepEqual(await orders(), before);
});

test('ASN-04: shipper đang nghỉ dù còn suất', async () => {
  await pg.exec(`
    UPDATE shipper SET trang_thai = 'NGHI' WHERE id = 11;
    INSERT INTO don_giao (id, trang_thai) VALUES (1,'CHUA_GAN');
  `);
  const before = await orders();
  assert.match((await assign(1, 11, 409)).loi, /đang nghỉ/);
  assert.deepEqual(await orders(), before);
});

test('ASN-05: giữ shipper cũ khi đơn chưa được phép gán lại', async () => {
  await pg.exec("INSERT INTO don_giao (id, trang_thai, shipper_id) VALUES (1,'DA_GAN',11),(2,'THAT_BAI',11)");
  const before = await orders();
  for (const row of before) {
    assert.equal((await assign(row.id, 12, 409)).trangThai, row.trang_thai);
  }
  assert.deepEqual(await orders(), before);
});
