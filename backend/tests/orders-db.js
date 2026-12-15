const { beforeEach, after } = require('node:test');
const { PGlite } = require('@electric-sql/pglite');
const { setup } = require('./support');
const db = require('../src/db');

function setupOrders() {
  const pg = new PGlite();
  db.trongGiaoDich = callback => pg.transaction(callback);
  setup((sql, params) => pg.query(sql, params));
  beforeEach(async () => {
    await pg.exec(`
      DROP TABLE IF EXISTS lich_su_trang_thai, don_giao, shipper, nguoi_dung;
      CREATE TABLE nguoi_dung (id int PRIMARY KEY, ho_ten text, sdt text);
      CREATE TABLE shipper (id int PRIMARY KEY, nguoi_dung_id int REFERENCES nguoi_dung,
        trang_thai text, so_don_toi_da int, bien_so text, khu_vuc_phu_trach int);
      CREATE TABLE don_giao (id int PRIMARY KEY, trang_thai text, shipper_id int REFERENCES shipper,
        phuong_xa text, han_giao date, trong_luong numeric DEFAULT 1.5, tien_cod numeric DEFAULT 150000);
      CREATE TABLE lich_su_trang_thai (id serial PRIMARY KEY, don_id int REFERENCES don_giao,
        trang_thai text, nguoi_cap_nhat int, ghi_chu text, anh_url text);
      INSERT INTO nguoi_dung VALUES (1,'An','01'), (2,'Bình','02'), (3,'Điều phối','03');
      INSERT INTO shipper VALUES (11,1,'RANH',2,'A',1), (12,2,'RANH',5,'B',2);
    `);
  });
  after(() => pg.close());
  return pg;
}

module.exports = { setupOrders };
