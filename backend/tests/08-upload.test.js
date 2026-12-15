const { test, before, after, beforeEach } = require('node:test');
const { createServer } = require('node:http');
const { once } = require('node:events');
const assert = require('node:assert/strict');
const { setup, token, request } = require('./support');

const files = new Map();
const auth = token('SHIPPER');
let offline = false;
let base;
const storage = createServer(async (req, res) => {
  if (req.method === 'POST') {
    if (offline) return res.writeHead(503).end();
    if (req.headers.apikey !== 'sb_test') return res.writeHead(401).end();
    const chunks = [];
    for await (const chunk of req) chunks.push(chunk);
    files.set(req.url, { type: req.headers['content-type'], bytes: Buffer.concat(chunks) });
    return res.writeHead(200).end();
  }
  const file = files.get(req.url.replace('/object/public/', '/object/'));
  if (!file) return res.writeHead(404).end();
  res.writeHead(200, { 'Content-Type': file.type }).end(file.bytes);
});

before(async () => {
  storage.listen(0, '127.0.0.1');
  await once(storage, 'listening');
  base = 'http://127.0.0.1:' + storage.address().port;
  process.env.SUPABASE_URL = ' ' + base + '/ ';
});
setup();
beforeEach(() => {
  files.clear();
  offline = false;
  process.env.SUPABASE_SERVICE_KEY = 'sb_test';
});
after(() => storage.close());

const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRuoAAAAASUVORK5CYII=', 'base64');

const jpeg = Buffer.from('/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAMCAgICAgMCAgIDAwMDBAYEBAQEBAgGBgUGCQgKCgkICQkKDA8MCgsOCwkJDRENDg8QEBEQCgwSExIQEw8QEBD/wAALCAABAAEBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8AVN//2Q==', 'base64');
const webp = Buffer.from('UklGRiIAAABXRUJQVlA4IBYAAAAwAQCdASoBAAEADsD+JaQAA3AAAAAA', 'base64');

function form(type = 'image/png', bytes = png, field = 'anh') {
  const data = new FormData();
  data.append(field, new Blob([bytes], { type }), 'sample.png');
  return data;
}

function upload(body, status = 200) {
  return request('/upload/anh', status, { method: 'POST', auth, body });
}

test('IMG-01: lưu đúng MIME, đuôi file và nội dung qua multipart', async () => {
  // The route determines the extension from MIME, independent of the original name.
  for (const [type, ext, bytes] of [['image/jpeg', 'jpg', jpeg], ['image/png', 'png', png], ['image/webp', 'webp', webp]]) {
    const { anhUrl } = await upload(form(type, bytes));
    assert.ok(anhUrl.startsWith(base + '/storage/v1/object/public/anh-bang-chung/1/'));
    assert.ok(anhUrl.endsWith('.' + ext));
    const response = await fetch(anhUrl);
    assert.equal(response.status, 200);
    assert.equal(response.headers.get('content-type'), type);
    assert.deepEqual(Buffer.from(await response.arrayBuffer()), bytes);
  }
});

test('IMG-02: chặn file trên 5 MiB trước khi gửi sang kho', async () => {
  const error = await upload(form('image/png', Buffer.alloc(5 * 1024 * 1024 + 1)), 400);
  assert.match(error.loi, /vượt quá 5 MB/);
  assert.equal(files.size, 0);
});

test('IMG-03: thiếu ảnh, sai MIME, sai tên trường hoặc nhiều file', async () => {
  const pair = form();
  pair.append('anh', new Blob([png], { type: 'image/png' }), 'second.png');
  for (const body of [new FormData(), form('image/gif')]) {
    assert.match((await upload(body, 400)).loi, /Thiếu ảnh hoặc sai định dạng/);
  }
  for (const body of [form('image/png', png, 'file'), pair]) {
    assert.match((await upload(body, 400)).loi, /Dữ liệu ảnh không hợp lệ/);
  }
  assert.equal(files.size, 0);
});

test('IMG-04: thiếu cấu hình kho ảnh', async () => {
  process.env.SUPABASE_SERVICE_KEY = '';
  assert.match((await upload(form(), 503)).loi, /chưa cấu hình/);
  assert.equal(files.size, 0);
});

test('IMG-05: kho trả lỗi thì API báo 502', async () => {
  offline = true;
  assert.match((await upload(form(), 502)).loi, /Không tải được ảnh/);
  assert.equal(files.size, 0);
});

test('IMG-06: hai ảnh trùng tên vẫn có URL riêng', async () => {
  const first = await upload(form());
  const second = await upload(form());
  assert.notEqual(first.anhUrl, second.anhUrl);
  assert.equal(files.size, 2);
  for (const { anhUrl } of [first, second]) {
    const response = await fetch(anhUrl);
    assert.equal(response.status, 200);
    await response.arrayBuffer();
  }
});
