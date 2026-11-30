const express = require('express');
const { truyVan } = require('../db');
const { xacThuc } = require('../middleware/auth');
const { boc } = require('../loi');

const router = express.Router();

// GET /ly-do-that-bai   (danh mục lý do chuẩn, app shipper hiện ra cho chọn khi giao thất bại)
router.get('/', xacThuc, boc(async (req, res) => {
  const r = await truyVan('SELECT id, ma, mo_ta FROM ly_do_that_bai ORDER BY id');
  res.json(r.rows);
}));

module.exports = router;
