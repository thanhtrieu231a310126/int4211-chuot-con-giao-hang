const { test } = require('node:test');
const assert = require('node:assert/strict');
const { setup, token, request } = require('./support');

const reasons = [{ id: 1, ma: 'TU_CHOI', mo_ta: 'Từ chối nhận' }];
const areas = [{ id: 1, ten: 'Quận 1', phuong_xa: 'Bến Thành' }];
let offline = false;
setup(async sql => {
  if (offline) throw new Error('Database offline');
  if (sql === 'SELECT 1') return { rows: [{}] };
  if (sql.includes('FROM ly_do_that_bai')) return { rows: reasons };
  if (sql.includes('FROM khu_vuc')) return { rows: areas };
  throw new Error(sql);
});

test('API-01: trang gốc và kết nối CSDL', async () => {
  assert.deepEqual(await request('/', 200), { ten: 'Chuot Con API', trangThai: 'ok' });
  const health = await request('/health', 200);
  assert.equal(health.csdl, 'ok');
  assert.equal(health.trangThai, 'ok');
  assert.equal(new Date(health.thoiGian).toISOString(), health.thoiGian);
});

test('API-02: mất kết nối CSDL', async t => {
  offline = true;
  t.after(() => { offline = false; });
  const health = await request('/health', 200);
  assert.equal(health.csdl, 'loi');
  assert.equal(health.trangThai, 'ok');
});

test('API-03: đường dẫn và JSON sai', async () => {
  assert.equal((await request('/missing', 404)).loi, 'Không tìm thấy đường dẫn');
  const error = await request('/auth/dang-nhap', 400, { method: 'POST', body: '{' });
  assert.equal(error.loi, 'Dữ liệu JSON không hợp lệ');
});

test('API-04: danh mục cho cả hai vai trò', async () => {
  for (const role of ['DIEU_PHOI', 'SHIPPER']) {
    const auth = token(role);
    const data = await request('/danh-muc', 200, { auth });
    assert.equal(data.trangThaiDon.length, 9);
    assert.equal(data.trangThaiShipper.length, 3);
    assert.deepEqual(data.khuVuc, areas);
    assert.deepEqual(data.lyDoThatBai, reasons);
    assert.deepEqual(await request('/ly-do-that-bai', 200, { auth }), reasons);
  }
});
