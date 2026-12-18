const { before, beforeEach, after } = require('node:test');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');
const { setup } = require('./support');
const db = require('../src/db');

function setupOrders() {
  const pg = new PGlite();
  db.trongGiaoDich = callback => pg.transaction(callback);
  setup((sql, params) => pg.query(sql, params));
  before(async () => {
    for (const file of ['schema.sql', 'triggers.sql']) {
      await pg.exec(readFileSync(path.join(__dirname, '../../docs/database', file), 'utf8'));
    }
  });
  beforeEach(async () => {
    await pg.exec(`
      TRUNCATE nguoi_dung, khu_vuc RESTART IDENTITY CASCADE;
      INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro) VALUES
        ('an@example.test','test','An','01','SHIPPER'),
        ('binh@example.test','test','Bình','02','SHIPPER'),
        ('dp@example.test','test','Điều phối','03','DIEU_PHOI');
      INSERT INTO khu_vuc (ten, phuong_xa) VALUES ('Trung tâm','Bến Thành'), ('Phía Bắc','Tân Định');
      INSERT INTO shipper (id, nguoi_dung_id, bien_so, khu_vuc_phu_trach, so_don_toi_da)
        VALUES (11,1,'A',1,2), (12,2,'B',2,5);
    `);
  });
  after(() => pg.close());
  return pg;
}

async function seedOrders(pg, orders) {
  const rows = orders.map(({ id, status = 'CHUA_GAN', shipper = null, area = 1, due = '2026-01-02' }) =>
    ({ id, status, shipper, area, due }));
  await pg.query(`
    INSERT INTO don_giao (id, ma_van_don, nguoi_nhan, sdt_nhan, dia_chi, khu_vuc_id,
                          trong_luong, tien_cod, shipper_id, trang_thai, han_giao)
    SELECT id, 'QA-' || id, 'Khách', '0900000000', '1 Lê Lợi', area,
           1.5, 150000, shipper, status, due
    FROM jsonb_to_recordset($1::jsonb) AS r(id int, status text, shipper int, area int, due timestamptz)
  `, [JSON.stringify(rows)]);
}

module.exports = { setupOrders, seedOrders };
