const { before, after } = require('node:test');
const { once } = require('node:events');
const assert = require('node:assert/strict');
const jwt = require('jsonwebtoken');

// Each test file runs in its own process with an isolated database stub.
process.env.DATABASE_URL = 'postgres://localhost:1/test';
process.env.JWT_SECRET = 'local-http-tests';
const db = require('../src/db');
let server;

function setup(query) {
  before(async () => {
    db.truyVan = query;
    const app = require('../src/index');
    server = app.listen(0, '127.0.0.1');
    await once(server, 'listening');
  });
  after(async () => {
    server?.close();
    await db.pool.end();
  });
}

function token(vaiTro, expiresIn = 600) {
  return jwt.sign({ id: vaiTro === 'DIEU_PHOI' ? 3 : 1, vaiTro }, process.env.JWT_SECRET, { expiresIn });
}

async function send(path, { method = 'GET', auth, body } = {}) {
  const multipart = body instanceof FormData;
  const headers = multipart ? {} : { 'Content-Type': 'application/json' };
  if (auth) headers.Authorization = 'Bearer ' + auth;
  const response = await fetch('http://127.0.0.1:' + server.address().port + path, {
    method, headers, body: multipart || typeof body === 'string' ? body : JSON.stringify(body),
  });
  return { status: response.status, data: await response.json() };
}

async function request(path, status, options) {
  const response = await send(path, options);
  const data = response.data;
  assert.equal(response.status, status, path + ' ' + JSON.stringify(data));
  return data;
}

module.exports = { setup, token, request, send };
