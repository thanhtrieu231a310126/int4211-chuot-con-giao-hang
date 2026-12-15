const { test } = require('node:test');
const assert = require('node:assert/strict');
const { setupOrders } = require('./orders-db');
const { send, token } = require('./support');

const pg = setupOrders();
const auth = token('DIEU_PHOI');

// HTTP requests overlap, but PGlite serializes transactions on one connection.
async function compete(attempts) {
  const responses = await Promise.all(attempts.map(([id, shipperId]) =>
    send('/don-giao/' + id + '/gan-shipper', {
      method: 'PATCH', auth, body: { shipperId },
    })
  ));
  assert.deepEqual(responses.map(r => r.status).sort(), [200, 409]);
  const winnerIndex = responses.findIndex(r => r.status === 200);
  const [id, shipperId] = attempts[winnerIndex];
  const winner = responses[winnerIndex].data;
  assert.equal(winner.id, id);
  assert.equal(winner.shipper_id, shipperId);
  assert.equal(winner.trang_thai, 'DA_GAN');
  const history = await pg.query('SELECT don_id, trang_thai, ghi_chu FROM lich_su_trang_thai');
  assert.deepEqual(history.rows, [{
    don_id: id, trang_thai: 'DA_GAN', ghi_chu: 'Gán cho shipper #' + shipperId,
  }]);
  return { winner, error: responses.find(r => r.status === 409).data };
}

test('ASN-06: hai đơn tranh suất cuối của một shipper', async () => {
  for (let round = 0; round < 3; round++) {
    await pg.exec(`
      TRUNCATE lich_su_trang_thai, don_giao;
      INSERT INTO don_giao (id, trang_thai, shipper_id) VALUES
        (1,'DA_LAY_HANG',11), (2,'CHUA_GAN',NULL), (3,'CHUA_GAN',NULL);
    `);
    const { winner, error } = await compete([[2, 11], [3, 11]]);
    assert.deepEqual([error.dangCam, error.toiDa], [2, 2]);
    const orders = await pg.query('SELECT id, trang_thai, shipper_id FROM don_giao ORDER BY id');
    assert.deepEqual(orders.rows[0], { id: 1, trang_thai: 'DA_LAY_HANG', shipper_id: 11 });
    for (const row of orders.rows.slice(1)) {
      const won = row.id === winner.id;
      assert.equal(row.shipper_id, won ? 11 : null);
      assert.equal(row.trang_thai, won ? 'DA_GAN' : 'CHUA_GAN');
    }
    assert.equal(orders.rows.length, 3);
  }
});

test('ASN-07: hai shipper cùng được chọn cho một đơn', async () => {
  await pg.exec("INSERT INTO don_giao (id, trang_thai) VALUES (1,'CHUA_GAN')");
  const { winner, error } = await compete([[1, 11], [1, 12]]);
  assert.equal(error.trangThai, 'DA_GAN');
  const orders = await pg.query('SELECT id, trang_thai, shipper_id FROM don_giao');
  assert.deepEqual(orders.rows, [{ id: 1, trang_thai: 'DA_GAN', shipper_id: winner.shipper_id }]);
});
