const { test } = require('node:test');
const assert = require('node:assert/strict');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { setup, token, request } = require('./support');

const password = 'local-test-only';
const hash = bcrypt.hashSync(password, 4);
const users = ['DIEU_PHOI', 'SHIPPER', 'SHIPPER'].map((vai_tro, index) => ({
  id: index + 1, email: index + '@example.test', ho_ten: 'Test ' + index,
  vai_tro, mat_khau_hash: hash,
}));

setup(async (sql, params) => {
  if (sql.includes('FROM nguoi_dung WHERE email')) {
    return { rows: users.filter(user => user.email === params[0]) };
  }
  if (sql.includes('FROM ly_do_that_bai')) return { rows: [] };
  throw new Error(sql);
});

function login(body, status) {
  return request('/auth/dang-nhap', status, { method: 'POST', body });
}

test('AUTH-01: đăng nhập và dùng JWT có hạn 7 ngày', async () => {
  for (const user of users) {
    const result = await login({ email: user.email, matKhau: password }, 200);
    assert.deepEqual(result.nguoiDung, {
      id: user.id, hoTen: user.ho_ten, vaiTro: user.vai_tro,
    });
    const claims = jwt.verify(result.token, process.env.JWT_SECRET);
    assert.equal(claims.exp - claims.iat, 7 * 86400);
    assert.equal(claims.id, user.id);
    assert.equal(claims.vaiTro, user.vai_tro);
    await request('/ly-do-that-bai', 200, { auth: result.token });
  }
});

test('AUTH-02: sai mật khẩu và email lạ trả cùng lỗi', async () => {
  for (const email of [users[0].email, 'unknown@example.test']) {
    const error = await login({ email, matKhau: 'wrong' }, 401);
    assert.equal(error.loi, 'Email hoặc mật khẩu không đúng');
  }
});

test('AUTH-03: thiếu thông tin đăng nhập', async () => {
  for (const body of [{ email: users[0].email }, { matKhau: password }, { email: '', matKhau: password }]) {
    assert.equal((await login(body, 400)).loi, 'Thiếu email hoặc mật khẩu');
  }
});

test('AUTH-04: thiếu token, token sai và hết hạn', async () => {
  assert.equal((await request('/danh-muc', 401)).loi, 'Thiếu token');
  for (const auth of ['invalid', token('SHIPPER', -60)]) {
    const error = await request('/danh-muc', 401, { auth });
    assert.equal(error.loi, 'Token không hợp lệ hoặc đã hết hạn');
  }
});

test('AUTH-05: từ chối truy cập sai vai trò', async () => {
  const cases = [
    ['SHIPPER', 'GET', '/don-giao'],
    ['SHIPPER', 'GET', '/shipper'],
    ['SHIPPER', 'PATCH', '/don-giao/1/gan-shipper'],
    ['DIEU_PHOI', 'GET', '/shipper/toi'],
    ['DIEU_PHOI', 'GET', '/shipper/toi/don'],
    ['DIEU_PHOI', 'PATCH', '/shipper/toi/trang-thai'],
    ['DIEU_PHOI', 'POST', '/upload/anh'],
  ];
  for (const [role, method, path] of cases) {
    const error = await request(path, 403, { method, auth: token(role) });
    assert.equal(error.loi, 'Không có quyền thực hiện');
  }
});
