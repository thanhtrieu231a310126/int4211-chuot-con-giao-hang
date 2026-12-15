const { test } = require('node:test');
const assert = require('node:assert/strict');
const { setupOrders } = require('./orders-db');
const { request, token } = require('./support');

const pg = setupOrders();
const auth = token('SHIPPER');
const dispatch = token('DIEU_PHOI');
const profile = (status = 200) => request('/shipper/toi', status, { auth });
const toggle = (body, status = 200) => request('/shipper/toi/trang-thai', status, {
  method: 'PATCH', auth, body,
});

function seed() {
  return pg.exec(`
    UPDATE shipper SET so_don_toi_da = 5 WHERE id = 11;
    INSERT INTO don_giao (id, trang_thai, shipper_id, han_giao) VALUES
      (1,'DA_GAN',11,'2026-01-02'),
      (2,'DA_LAY_HANG',11,'2026-01-01'),
      (3,'DANG_GIAO',11,'2026-01-02'),
      (4,'THANH_CONG',11,'2026-01-01'),
      (5,'DA_GAN',12,'2026-01-01');
  `);
}

test('SHP-01: tải theo shipper chỉ tính đơn đang cầm', async () => {
  await seed();
  const rows = await request('/shipper', 200, { auth: dispatch });
  assert.deepEqual(rows.map(row => [row.id, row.so_don_dang_cam]), [[11, 3], [12, 1]]);
  assert.equal(rows[0].so_don_toi_da, 5);
  assert.equal(rows[0].khu_vuc_phu_trach, 1);
  assert.equal(rows[0].trang_thai, 'RANH');
});

test('SHP-02: trạng thái nhận đơn trên hồ sơ cá nhân', async () => {
  await seed();
  for (const status of ['RANH', 'BAN', 'NGHI']) {
    await pg.query('UPDATE shipper SET trang_thai = $1 WHERE id = 11', [status]);
    const row = await profile();
    assert.equal(row.id, 11);
    assert.equal(row.trang_thai, status);
    assert.equal(row.nhan_don, status !== 'NGHI');
    assert.equal(row.so_don_dang_cam, 3);
  }
});

test('SHP-03: lấy đơn theo token kể cả khi truyền mã shipper khác', async () => {
  await seed();
  for (const suffix of ['', '?shipper=12']) {
    const rows = await request('/shipper/toi/don' + suffix, 200, { auth });
    assert.deepEqual(rows.map(row => row.id), [2, 1, 3]);
  }
  await pg.exec("UPDATE don_giao SET trang_thai = 'THANH_CONG' WHERE shipper_id = 11");
  assert.deepEqual(await request('/shipper/toi/don', 200, { auth }), []);
});

test('SHP-04: nghỉ vẫn giao đơn cũ, bật lại để nhận đơn mới', async () => {
  await pg.exec("INSERT INTO don_giao (id,trang_thai,shipper_id) VALUES (1,'DA_GAN',11),(2,'CHUA_GAN',NULL)");
  const assign = status => request('/don-giao/2/gan-shipper', status, {
    method: 'PATCH', auth: dispatch, body: { shipperId: 11 },
  });
  const off = await toggle({ nhanDon: false });
  assert.equal(off.trang_thai, 'NGHI');
  assert.equal(off.so_don_dang_cam, 1);
  assert.equal((await profile()).nhan_don, false);
  assert.match((await assign(409)).loi, /đang nghỉ/);
  const current = await request('/don-giao/1/trang-thai', 200, {
    method: 'PATCH', auth, body: { trangThai: 'DA_LAY_HANG' },
  });
  assert.equal(current.trang_thai, 'DA_LAY_HANG');
  const on = await toggle({ nhanDon: true });
  assert.equal(on.trang_thai, 'RANH');
  assert.equal(on.nhan_don, true);
  assert.equal((await assign(200)).shipper_id, 11);
  assert.equal((await profile()).so_don_dang_cam, 2);
});

test('SHP-05: dữ liệu công tắc sai và tài khoản thiếu hồ sơ', async () => {
  for (const body of [{ nhanDon: 'false' }, {}]) {
    assert.equal((await toggle(body, 400)).loi, 'nhanDon phải là true hoặc false');
  }
  assert.equal((await profile()).trang_thai, 'RANH');
  await pg.exec('DELETE FROM shipper WHERE id = 11');
  const missing = 'Tài khoản chưa có hồ sơ shipper';
  assert.equal((await profile(404)).loi, missing);
  assert.equal((await toggle({ nhanDon: true }, 404)).loi, missing);
});
