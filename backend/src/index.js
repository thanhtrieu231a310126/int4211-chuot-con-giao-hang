require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const { truyVan } = require('./db');

const TAG = '[CHUOT_CON]';

// Thiếu biến môi trường thì dừng ngay và báo rõ, thay vì chạy rồi lỗi 502 khó đoán
for (const ten of ['DATABASE_URL', 'JWT_SECRET']) {
  if (!process.env[ten]) {
    console.error(TAG, `Thiếu biến môi trường ${ten}`);
    process.exit(1);
  }
}

const app = express();
app.use(cors());
app.use(express.json());

// Trang gốc: trình duyệt thấy trang giới thiệu, app/code gọi vẫn nhận JSON như cũ
app.get('/', (req, res) => {
  if (req.accepts(['json', 'html']) === 'html')
    return res.sendFile(path.join(__dirname, 'trang-chu.html'));
  res.json({ ten: 'Chuot Con API', trangThai: 'ok' });
});

// Kiểm tra sức khỏe: Render và thầy mở đường dẫn này để biết server còn sống
app.get('/health', async (req, res) => {
  let csdl = 'ok';
  try {
    await truyVan('SELECT 1');
  } catch (e) {
    csdl = 'loi';
  }
  res.json({ trangThai: 'ok', csdl, thoiGian: new Date().toISOString() });
});

app.use('/auth', require('./routes/auth'));
app.use('/don-giao', require('./routes/donGiao'));
app.use('/shipper', require('./routes/shipper'));
app.use('/ly-do-that-bai', require('./routes/lyDo'));
app.use('/upload', require('./routes/upload').router);
app.use('/danh-muc', require('./routes/danhMuc'));
app.use('/doi-soat', require('./routes/doiSoat'));
app.use('/bao-cao', require('./routes/baoCao'));

app.use((req, res) => res.status(404).json({ loi: 'Không tìm thấy đường dẫn' }));

// Bộ xử lý lỗi chung
app.use((err, req, res, next) => {
  if (err.type === 'entity.parse.failed')
    return res.status(400).json({ loi: 'Dữ liệu JSON không hợp lệ' });
  if (err.maHttp)
    return res.status(err.maHttp).json({ loi: err.message, ...err.them });
  console.error(TAG, err);
  res.status(500).json({ loi: 'Lỗi máy chủ' });
});

if (require.main === module) {
  const PORT = process.env.PORT || 3000;
  app.listen(PORT, () => console.log(TAG, `Server chạy ở cổng ${PORT}`));
}

module.exports = app;
