const { test } = require('node:test');
const assert = require('node:assert/strict');
const { setupOrders, seedOrders } = require('./orders-db');
const { request, send, token } = require('./support');

process.env.SUPABASE_URL = 'https://storage.example.test';
const anhUrl = process.env.SUPABASE_URL + '/storage/v1/object/public/anh-bang-chung/1/test.jpg';
const pg = setupOrders();
const auth = token('SHIPPER');
const path = '/don-giao/1/trang-thai';

function seed(status = 'DANG_GIAO', shipper = 11) {
  return seedOrders(pg, [{ id: 1, status, shipper }]);
}

function change(trangThai, status, extra = {}) {
  return request(path, status, { method: 'PATCH', auth, body: { trangThai, ...extra } });
}

async function history() {
  return (await pg.query('SELECT * FROM lich_su_trang_thai ORDER BY id')).rows;
}

async function unchanged(status) {
  const result = await pg.query('SELECT trang_thai FROM don_giao WHERE id = 1');
  assert.equal(result.rows[0].trang_thai, status);
  assert.deepEqual(await history(), []);
}

test('STS-01: không nhảy từ đã gán đến thành công', async () => {
  await seed('DA_GAN');
  const error = await change('THANH_CONG', 409);
  assert.deepEqual([error.tu, error.den, error.duocPhep], ['DA_GAN', 'THANH_CONG', ['DA_LAY_HANG']]);
  await unchanged('DA_GAN');
});

test('STS-02: shipper khác và điều phối không thể lấy hàng thay', async () => {
  await seed('DA_GAN', 12);
  await change('DA_LAY_HANG', 403);
  const error = await request(path, 409, {
    auth: token('DIEU_PHOI'), method: 'PATCH', body: { trangThai: 'DA_LAY_HANG' },
  });
  assert.deepEqual(error.duocPhep, ['DA_HUY']);
  await unchanged('DA_GAN');
});

test('STS-03: thất bại cần mã lý do hợp lệ', async () => {
  await seed();
  for (const lyDoId of [undefined, '1', 999]) {
    const error = await change('THAT_BAI', 400, { anhUrl, lyDoId });
    assert.match(error.loi, lyDoId === 999 ? /không tồn tại/ : /phải chọn lý do/);
  }
  await unchanged('DANG_GIAO');
});

test('STS-04: thất bại có lý do vẫn cần ảnh, gửi lại đủ dữ liệu lưu đúng lịch sử', async () => {
  await seed();
  await pg.exec("INSERT INTO ly_do_that_bai (id, ma, mo_ta) VALUES (1,'TU_CHOI','Khách từ chối')");
  assert.match((await change('THAT_BAI', 400, { lyDoId: 1 })).loi, /ảnh bằng chứng/);
  await unchanged('DANG_GIAO');
  await change('THAT_BAI', 200, { lyDoId: 1, anhUrl });
  const rows = await history();
  assert.equal(rows.length, 1);
  assert.equal(rows[0].ly_do_id, 1);
  assert.equal(rows[0].ghi_chu, '[TU_CHOI] Khách từ chối');
  assert.equal(rows[0].anh_url, anhUrl);
});

test('STS-05: ghi chú tối đa 500 ký tự', async () => {
  await seed();
  for (const ghiChu of ['x'.repeat(501), 123]) {
    assert.match((await change('THANH_CONG', 400, { ghiChu, anhUrl })).loi, /Ghi chú/);
  }
  await unchanged('DANG_GIAO');
  const ghiChu = 'x'.repeat(500);
  await change('THANH_CONG', 200, { ghiChu, anhUrl });
  assert.equal((await history())[0].ghi_chu, ghiChu);
});

test('STS-06: sai mã đơn hoặc thiếu trạng thái', async () => {
  await seed();
  for (const [id, status] of [['abc', 400], [999, 404]]) {
    await request('/don-giao/' + id + '/trang-thai', status, {
      method: 'PATCH', auth, body: { trangThai: 'DA_LAY_HANG' },
    });
  }
  for (const value of [undefined, 123]) assert.match((await change(value, 400)).loi, /Thiếu trạng thái/);
  await unchanged('DANG_GIAO');
});

test('STS-07: sau lấy hàng chỉ được bắt đầu giao', async () => {
  await seed('DA_LAY_HANG');
  for (const value of ['UNKNOWN', 'DA_GAN']) {
    assert.deepEqual((await change(value, 409)).duocPhep, ['DANG_GIAO']);
  }
  await unchanged('DA_LAY_HANG');
});

test('STS-08: BR-07 chặn giao thành công thiếu ảnh', async () => {
  await seed();
  assert.match((await change('THANH_CONG', 400)).loi, /ảnh bằng chứng/);
  await unchanged('DANG_GIAO');
});

test('STS-09: gửi lại kết quả thành công chỉ ghi một lần', async () => {
  await seed();
  await change('THANH_CONG', 200, { anhUrl });
  const error = await change('THANH_CONG', 409, { anhUrl });
  assert.equal(error.tu, 'THANH_CONG');
  assert.deepEqual(error.duocPhep, []);
  assert.deepEqual((await history()).map(row => row.trang_thai), ['THANH_CONG']);
});

test('STS-10: hai yêu cầu lấy hàng đồng thời chỉ ghi một lần', async () => {
  await seed('DA_GAN');
  const pickup = () => send(path, { method: 'PATCH', auth, body: { trangThai: 'DA_LAY_HANG' } });
  const results = await Promise.all([pickup(), pickup()]);
  assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
  assert.deepEqual((await history()).map(row => row.trang_thai), ['DA_LAY_HANG']);
});

test('STS-11: từ chối đường dẫn ảnh sai hoặc ngoài kho', async () => {
  await seed();
  for (const url of [123, 'local.jpg', 'https://outside.example.test/image.jpg']) {
    const error = await change('THANH_CONG', 400, { anhUrl: url });
    assert.match(error.loi, String(url).startsWith('https') ? /upload/ : /Đường dẫn ảnh/);
  }
  await unchanged('DANG_GIAO');
});
