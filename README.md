# Chuột Con – Hệ thống điều phối giao hàng chặng cuối nội thành

Đồ án cuối kỳ INT4211 – Lập trình trên các thiết bị di động · Đề 6 · Nhóm Chuột Con.

Hệ thống gồm một **bàn điều phối** trên Android cho người điều phối và quản lý, một **app shipper** bằng Flutter, dùng chung một backend Node.js và một cơ sở dữ liệu PostgreSQL. Mọi quy tắc nghiệp vụ (giới hạn số đơn của shipper, bước chuyển trạng thái, quyền theo vai trò) do backend quyết định.

## Đường dẫn

| Thành phần | Địa chỉ |
|---|---|
| Backend (Render) | https://chuot-con-backend.onrender.com |
| Kiểm tra sức khỏe | https://chuot-con-backend.onrender.com/health |
| Tài liệu API | [`backend/api.md`](backend/api.md) |
| Phân tích nghiệp vụ | [`docs/PHAN_TICH_NGHIEP_VU.md`](docs/PHAN_TICH_NGHIEP_VU.md) |
| Đặc tả use case, sơ đồ | [`use-case/`](use-case/) |
| Lược đồ CSDL, trigger, dữ liệu mẫu | [`docs/database/`](docs/database/) |
| Ca kiểm thử theo luồng | [`docs/TEST_CASE_THEO_FLOW.md`](docs/TEST_CASE_THEO_FLOW.md) |

Render gói Free ngủ sau 15 phút không có yêu cầu. Lần gọi đầu mất 30–60 giây, nên mở link `/health` trước khi dùng app.

## Tài khoản thử nghiệm

Mật khẩu chung: `123456`

| Vai trò | Email | Dùng ở | Thấy gì |
|---|---|---|---|
| Quản lý (`QUAN_LY`) | `quanly@chuotcon.vn` | App Admin | Mọi tab: điều phối, giám sát, shipper, đối soát, báo cáo |
| Điều phối (`DIEU_PHOI`) | `dieuphoi@chuotcon.vn`, `dieuphoi2@chuotcon.vn` | App Admin | Điều phối, giám sát, xem shipper; không quản lý shipper, không đối soát, không xem báo cáo |
| Shipper (`SHIPPER`) | `shipper1@chuotcon.vn` … `shipper10@chuotcon.vn` | App Shipper | Đơn của mình, cập nhật giao hàng, COD của mình |

Gợi ý thử: `shipper1` giới hạn 2 đơn (thử lỗi gán vượt), `shipper5` và `shipper9` đang nghỉ (thử lỗi gán cho shipper nghỉ).

## Cấu trúc thư mục

```
admin-android/    App Admin – Android, Java + XML, Retrofit
client-flutter/   App Shipper – Flutter, gói http
backend/          REST API – Node.js 20 + Express 4 + pg, JWT, bcrypt
docs/database/    schema.sql, triggers.sql, seed.sql, ERD
docs/             Phân tích nghiệp vụ, ca kiểm thử
use-case/         Đặc tả và sơ đồ use case
```

## Cài app lên điện thoại

Tải hai file APK bản release mà nhóm nộp kèm, mở file trên điện thoại Android 7.0 trở lên rồi bấm **Cài đặt**. Nếu máy hỏi "Cho phép cài từ nguồn này?" thì bấm **Cho phép**. Cả hai app gọi thẳng backend trên Render, không cần cấu hình thêm.

## Chạy từ mã nguồn

### 1. Cơ sở dữ liệu (Supabase)

1. Tạo dự án Supabase gói Free.
2. Vào **SQL Editor**, chạy lần lượt `docs/database/schema.sql` → `triggers.sql` → `seed.sql`.
3. Vào **Storage**, tạo bucket công khai tên `anh-bang-chung` để lưu ảnh bằng chứng.

### 2. Backend

Yêu cầu Node.js 20 trở lên.

```bash
cd backend
npm install
cp .env.example .env        # rồi điền giá trị thật, xem chú thích trong file
npm run dev                 # chạy ở http://localhost:3000
npm test                    # chạy bộ kiểm thử tự động (không cần CSDL thật)
```

Biến môi trường (`backend/.env`, **không commit**):

| Biến | Lấy ở đâu |
|---|---|
| `DATABASE_URL` | Supabase → Connect → **Session pooler** (cổng 5432). Không dùng Direct connection vì Render chỉ có IPv4 |
| `JWT_SECRET` | Chuỗi ngẫu nhiên dài ít nhất 32 ký tự |
| `SUPABASE_URL` | Supabase → Project Settings → Data API → Project URL |
| `SUPABASE_SERVICE_KEY` | Supabase → Project Settings → API Keys → Secret key. Chỉ để ở backend, không đưa vào app |

Deploy lên Render: tạo **Web Service** từ repo, Root Directory `backend`, Build Command `npm install`, Start Command `npm start`, khai báo 4 biến môi trường như trên.

### 3. App Admin (Android)

1. Android Studio → **Open** → chọn thư mục `admin-android`.
2. Chờ Gradle đồng bộ, chọn máy ảo hoặc điện thoại, bấm **Run**.
3. Đăng nhập bằng `quanly@chuotcon.vn` hoặc `dieuphoi@chuotcon.vn`.

Địa chỉ backend nằm trong `ApiClient.java` (`BASE_URL`). Chạy backend trên máy thì đổi thành `http://10.0.2.2:3000/` cho máy ảo.

### 4. App Shipper (Flutter)

Yêu cầu Flutter 3.35 trở lên.

```bash
cd client-flutter
flutter pub get
flutter run
```

Đăng nhập bằng một tài khoản `shipperN@chuotcon.vn`. Địa chỉ backend nằm trong `lib/config/api_config.dart`.

Build APK release: `flutter build apk --release`, file ra ở `build/app/outputs/flutter-apk/app-release.apk`.

## Điểm nhấn kỹ thuật

- **Chặn gán vượt số đơn tối đa:** gán đơn chạy trong một transaction, khóa dòng shipper bằng `SELECT … FOR UPDATE` trước khi đếm số đơn đang cầm, nên hai người bấm gán cùng lúc cũng không vượt giới hạn. CSDL có thêm trigger chặn lần hai.
- **Lịch sử trạng thái chỉ được thêm:** mỗi lần đổi trạng thái thêm một dòng vào `lich_su_trang_thai` (ai đổi, lúc nào, lý do, ảnh). Trigger CSDL chặn mọi lệnh `UPDATE` và `DELETE` trên bảng này.
- **Phân quyền ở máy chủ:** gọi API ngoài quyền bằng Postman vẫn bị trả 403; shipper chỉ thao tác được đơn của chính mình (mã shipper lấy từ token).

## Thành viên

| MSSV | Họ tên | Phụ trách |
|---|---|---|
| 231A010044 | Nguyễn Trọng Bình (trưởng nhóm) | Backend, triển khai Render, tích hợp API |
| 201A290025 | Nguyễn Quang Đại Hưng | Cơ sở dữ liệu, ERD, dữ liệu mẫu |
| 231A010584 | Trần Phạm Xuân Thành | App Admin (Android) |
| 241A030192 | Lê Hoàng Anh Kiệt | App Shipper (Flutter) |
| 231A310126 | Nguyễn Thị Thanh Triều | Đặc tả use case, kiểm thử, báo cáo |

Xác nhận tài khoản GitHub:

- 231A010044 - Nguyễn Trọng Bình - Đã xác nhận tài khoản GitHub
- 231A010584 - Trần Phạm Xuân Thành - Đã xác nhận tài khoản GitHub
- 241A030192 - Lê Hoàng Anh Kiệt - Đã xác nhận tài khoản GitHub
- 201A290025 - Nguyễn Quang Đại Hưng - Đã xác nhận tài khoản GitHub
- 231A310126 - Nguyễn Thị Thanh Triều - Đã xác nhận tài khoản GitHub
