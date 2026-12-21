# Tài liệu API – Nhóm Chuột Con (Đề 6)

Backend hệ thống điều phối giao hàng chặng cuối nội thành.

- **Địa chỉ gốc (BASE_URL):** `https://chuot-con-backend.onrender.com` — chạy ở máy thì là `http://localhost:3000`
  - Máy ảo Android gọi máy tính thì dùng `http://10.0.2.2:3000`
- Dữ liệu gửi và nhận đều là JSON (`Content-Type: application/json`).
- Render gói Free sẽ "ngủ" sau 15 phút không ai gọi. Lần gọi đầu tiên có thể mất 30–50 giây, app nên đặt timeout ít nhất 60 giây.

## 1. Gửi token

Mọi API trừ `/health` và `/auth/dang-nhap` đều cần token lấy từ API đăng nhập, gửi trong header:

```
Authorization: Bearer <token>
```

Token hết hạn sau **7 ngày**. Khi nhận mã 401, app xóa token đã lưu và quay về màn hình đăng nhập.

## 2. Định dạng lỗi

Mọi lỗi đều trả về một object có trường `loi`, một số lỗi kèm thêm thông tin:

```json
{ "loi": "Shipper đã đủ số đơn tối đa", "dangCam": 2, "toiDa": 2 }
```

| Mã | Ý nghĩa |
|---|---|
| 200 | Thành công |
| 201 | Tạo mới thành công (đơn, shipper, giấy tờ, phiếu đối soát) |
| 400 | Dữ liệu gửi lên thiếu hoặc sai định dạng. Lỗi ở một ô nhập thì kèm `truong` (ví dụ `"truong": "sdtNhan"`) để app tô đỏ đúng ô |
| 401 | Thiếu token, token sai, token hết hạn, hoặc sai email/mật khẩu |
| 403 | Đúng token nhưng sai vai trò (ví dụ shipper gọi API của điều phối) |
| 404 | Không tìm thấy đơn, shipper hoặc đường dẫn |
| 409 | Vi phạm nghiệp vụ (shipper đủ đơn, đơn không ở trạng thái chờ gán...) |
| 500 | Lỗi máy chủ |

## 3. Mã trạng thái dùng chung

**Vai trò (`vai_tro`):** `QUAN_LY`, `DIEU_PHOI` (app Admin), `SHIPPER` (app Shipper)

| Vai trò | Được làm |
|---|---|
| `QUAN_LY` | Mọi việc của `DIEU_PHOI`, thêm: thêm / sửa shipper và giấy tờ, đối soát COD, báo cáo hiệu suất |
| `DIEU_PHOI` | Bàn điều phối, tạo / sửa / hủy đơn, gán shipper, giám sát, xử lý đơn thất bại, xem danh sách và chi tiết shipper |
| `SHIPPER` | Đơn của mình, cập nhật tiến trình giao, tải ảnh, bật/tắt nhận đơn, COD của mình |

Gọi API ngoài quyền trả **403** `Không có quyền thực hiện`, kể cả khi gọi thẳng bằng Postman. App Admin dựa vào `vaiTro` trong phản hồi đăng nhập để ẩn các tab quản lý với điều phối viên.

**Trạng thái đơn (`trang_thai` của `don_giao`):**

| Mã | Hiển thị |
|---|---|
| `CHUA_GAN` | Chưa gán |
| `DA_GAN` | Đã gán |
| `DA_LAY_HANG` | Đã lấy hàng |
| `DANG_GIAO` | Đang giao |
| `THANH_CONG` | Giao thành công |
| `THAT_BAI` | Giao thất bại |
| `CHO_GIAO_LAI` | Chờ giao lại |
| `DA_HOAN_TRA` | Đã hoàn trả |
| `DA_HUY` | Đã hủy |

Shipper được tính là **đang cầm** đơn khi đơn ở `DA_GAN`, `DA_LAY_HANG` hoặc `DANG_GIAO`.

**Trạng thái shipper:** `RANH`, `BAN`, `NGHI`

## 4. Tài khoản thử nghiệm

Mật khẩu chung: `123456`

Lấy từ dữ liệu mẫu `docs/database/seed.sql` (Hưng).

| Email | Vai trò | Ghi chú |
|---|---|---|
| `quanly@chuotcon.vn` | QUAN_LY | App Admin, thấy đủ mọi tab |
| `dieuphoi@chuotcon.vn`, `dieuphoi2@chuotcon.vn` | DIEU_PHOI | App Admin, không thấy quản lý shipper / đối soát / báo cáo |
| `shipper1@chuotcon.vn` | SHIPPER | Shipper #1, giới hạn 2 đơn, dễ thử lỗi "đủ số đơn" |
| `shipper2@chuotcon.vn` … `shipper10@chuotcon.vn` | SHIPPER | Shipper #5 và #9 đang `NGHI`, thử lỗi gán cho shipper nghỉ |

---

## 5. Danh sách API

| Phương thức | Đường dẫn | Vai trò | Dùng cho |
|---|---|---|---|
| GET | `/health` | Không cần | Kiểm tra server |
| POST | `/auth/dang-nhap` | Không cần | Cả hai app |
| GET | `/don-giao` | DIEU_PHOI, QUAN_LY | App Admin – bàn điều phối, theo dõi đơn |
| POST | `/don-giao` | DIEU_PHOI, QUAN_LY | App Admin – tạo đơn |
| GET | `/don-giao/:id` | Cả ba (shipper chỉ đơn của mình) | Chi tiết đơn kèm lịch sử trạng thái |
| PUT | `/don-giao/:id` | DIEU_PHOI, QUAN_LY | App Admin – sửa đơn khi shipper chưa lấy hàng |
| PATCH | `/don-giao/:id/gan-shipper` | DIEU_PHOI, QUAN_LY | App Admin – gán đơn |
| PATCH | `/don-giao/:id/trang-thai` | SHIPPER, DIEU_PHOI, QUAN_LY | Flutter – cập nhật tiến trình giao; Admin – xử lý đơn thất bại, hủy đơn |
| GET | `/shipper` | DIEU_PHOI, QUAN_LY | App Admin – chọn shipper khi gán, quản lý shipper |
| POST | `/shipper` | QUAN_LY | App Admin – thêm shipper kèm tài khoản |
| GET | `/shipper/:id` | DIEU_PHOI, QUAN_LY | App Admin – chi tiết shipper kèm giấy tờ |
| PUT | `/shipper/:id` | QUAN_LY | App Admin – sửa shipper, giới hạn số đơn, khóa nhận đơn |
| POST | `/shipper/:id/giay-to` | QUAN_LY | App Admin – thêm CCCD, GPLX, đăng ký xe |
| GET | `/shipper/toi/don` | SHIPPER | App Flutter – đơn được gán |
| GET | `/shipper/toi/cod` | SHIPPER | App Flutter – COD đang giữ trong ngày + lịch sử đối soát |
| GET | `/shipper/toi/cod/dang-giu` | SHIPPER | App Flutter – tổng COD còn giữ cộng dồn qua các ngày chưa nộp đủ |
| GET | `/doi-soat` | QUAN_LY | App Admin – danh sách phiếu đối soát COD |
| GET | `/doi-soat/:id` | QUAN_LY | App Admin – chi tiết phiếu kèm các đơn |
| POST | `/doi-soat` | QUAN_LY | App Admin – lập phiếu, máy chủ tự cộng COD |
| POST | `/doi-soat/:id/xac-nhan` | QUAN_LY | App Admin – nhập tiền đã nộp, máy chủ tính chênh lệch |
| GET | `/bao-cao/hieu-suat` | QUAN_LY | App Admin – báo cáo theo khu vực |
| GET | `/ly-do-that-bai` | Cả hai | Flutter – danh sách lý do khi giao thất bại |
| POST | `/upload/anh` | SHIPPER | Flutter – tải ảnh bằng chứng, nhận `anhUrl` |
| GET | `/shipper/toi` | SHIPPER | Flutter – hồ sơ + trạng thái nhận đơn hiện tại |
| PATCH | `/shipper/toi/trang-thai` | SHIPPER | Flutter – bật/tắt nhận đơn |
| GET | `/danh-muc` | Cả hai | Mọi danh mục: trạng thái đơn, trạng thái shipper, lý do thất bại, khu vực |

### GET /health

Kiểm tra server còn chạy và kết nối được cơ sở dữ liệu.

Phản hồi 200:

```json
{ "trangThai": "ok", "csdl": "ok", "thoiGian": "2026-11-21T08:00:00.000Z" }
```

`csdl` là `"loi"` nếu server chạy nhưng không kết nối được cơ sở dữ liệu.

### POST /auth/dang-nhap

Body:

```json
{ "email": "dieuphoi@chuotcon.vn", "matKhau": "123456" }
```

Phản hồi 200:

```json
{
  "token": "eyJhbGciOiJIUzI1NiIs...",
  "nguoiDung": { "id": 1, "hoTen": "Điều phối A", "vaiTro": "DIEU_PHOI" }
}
```

App lưu `token` để gửi kèm các API sau, dùng `vaiTro` để mở đúng màn hình.

| Lỗi | Khi nào |
|---|---|
| 400 `Thiếu email hoặc mật khẩu` | Thiếu một trong hai trường |
| 401 `Email hoặc mật khẩu không đúng` | Sai email hoặc sai mật khẩu (cùng một thông báo) |

### GET /don-giao

Danh sách đơn cho bàn điều phối. Tối đa 500 đơn, sắp theo hạn giao gần nhất.

Tham số lọc (đều không bắt buộc, có thể kết hợp):

| Tham số | Ví dụ | Ý nghĩa |
|---|---|---|
| `trangThai` | `CHUA_GAN` | Lọc theo trạng thái đơn |
| `phuongXa` | `Phường Bến Thành` | Lọc theo phường/xã (nhớ mã hóa URL) |
| `khuVucId` | `1` | Lọc theo mã khu vực (lấy từ `GET /danh-muc`) |
| `shipper` | `1` | Lọc theo mã shipper |
| `tuKg`, `denKg` | `1`, `5` | Lọc theo trọng lượng, tính cả hai đầu. Số âm trả 400 |

Ví dụ: `GET /don-giao?trangThai=CHUA_GAN&phuongXa=Ph%C6%B0%E1%BB%9Dng%20B%E1%BA%BFn%20Th%C3%A0nh`

Phản hồi 200 (mảng):

```json
[
  {
    "id": 167,
    "ma_van_don": "VD20261202017",
    "nguoi_gui": "Giày Thể Thao Chính Hãng",
    "dia_chi_lay": "19 Quốc Hương, TP. Thủ Đức",
    "nguoi_nhan": "Đặng Hoàng Trí",
    "sdt_nhan": "0901876517",
    "dia_chi": "18 Lê Lợi, Phường Bến Thành, Quận 1",
    "khu_vuc_id": 1,
    "trong_luong": "1.20",
    "tien_cod": "860000.00",
    "shipper_id": null,
    "trang_thai": "CHUA_GAN",
    "han_giao": "2026-12-02T10:15:00.000Z",
    "ghi_chu": null,
    "phuong_xa": "Phường Bến Thành",
    "ten_khu_vuc": "Quận 1",
    "ten_shipper": null
  }
]
```

Lưu ý:
- `trong_luong` và `tien_cod` trả về dạng **chuỗi** (kiểu NUMERIC của PostgreSQL), app tự đổi sang số.
- Bảng `don_giao` lưu `khu_vuc_id`; `phuong_xa` và `ten_khu_vuc` là máy chủ JOIN từ bảng `khu_vuc` để app hiển thị.
- Mọi API trả về một đơn (tạo, sửa, gán, đổi trạng thái) đều trả đủ các trường như trên.

### GET /don-giao/:id

Chi tiết một đơn kèm toàn bộ lịch sử trạng thái (cũ nhất trước). Điều phối xem được mọi đơn; shipper chỉ xem được đơn đang gán cho mình (đơn của người khác trả 403).

Phản hồi 200: các trường như `GET /don-giao`, thêm `sdt_shipper` và mảng `lichSu`:

```json
{
  "id": 1, "ma_van_don": "VD20261126001", "trang_thai": "THANH_CONG", "phuong_xa": "Phường Bến Thành",
  "ten_shipper": "Nguyễn Văn An", "sdt_shipper": "0901234501",
  "lichSu": [
    { "id": 1, "trang_thai": "CHUA_GAN", "thoi_diem": "2026-11-25T23:15:00.000Z", "ghi_chu": "Tạo đơn mới trên hệ thống",
      "anh_url": null, "ly_do_id": null, "ly_do": null,
      "nguoi_cap_nhat": 1, "ten_nguoi_cap_nhat": "Trần Ngọc Lan", "vai_tro": "DIEU_PHOI" }
  ]
}
```

`ly_do` là tên lý do thất bại (chỉ có ở dòng `THAT_BAI`), `anh_url` là ảnh bằng chứng (dòng `THANH_CONG` / `THAT_BAI`).

| Lỗi | Khi nào |
|---|---|
| 400 `Mã đơn không hợp lệ` | `:id` không phải số |
| 403 `Đơn này không được gán cho bạn` | Shipper xem đơn của người khác |
| 404 `Không tìm thấy đơn` | Mã không tồn tại |

### POST /don-giao

Điều phối tạo đơn mới. Đơn luôn ở `CHUA_GAN` và có sẵn dòng lịch sử đầu tiên.

Body:

| Trường | Bắt buộc | Ghi chú |
|---|---|---|
| `nguoiNhan` | Có | Tối đa 100 ký tự |
| `sdtNhan` | Có | 10–11 chữ số, bắt đầu bằng 0 |
| `diaChi` | Có | Số nhà, đường. Tối đa 300 ký tự |
| `khuVucId` | Có | `id` trong `khuVuc` của `GET /danh-muc` |
| `trongLuong` | Có | Kg, lớn hơn 0, tối đa 1000 |
| `tienCod` | Có | Từ 0 trở lên (0 là đơn không thu hộ) |
| `hanGiao` | Có | Thời điểm ISO, ví dụ `2026-12-20T17:00:00+07:00`. Không được ở quá khứ |
| `nguoiGui`, `diaChiLay`, `ghiChu` | Không | |
| `maVanDon` | Không | Bỏ trống thì máy chủ tự sinh `VD` + ngày + số thứ tự, ví dụ `VD202612140201` |

```json
{ "nguoiNhan": "Nguyễn Văn A", "sdtNhan": "0912345678", "diaChi": "12 Lê Lợi", "khuVucId": 1,
  "trongLuong": 1.5, "tienCod": 250000, "hanGiao": "2026-12-20T17:00:00+07:00" }
```

Phản hồi **201**: đơn vừa tạo (các trường như `GET /don-giao`).

| Lỗi | Khi nào |
|---|---|
| 400 `Thiếu ...` / `... không hợp lệ`, kèm `truong` | Thiếu trường bắt buộc hoặc sai định dạng |
| 400 `Khu vực không có trong danh mục` | `khuVucId` không tồn tại |
| 400 `Hạn giao đã qua` | `hanGiao` ở quá khứ |
| 409 `Mã vận đơn đã tồn tại` | Tự nhập `maVanDon` bị trùng |

### PUT /don-giao/:id

Sửa đơn khi shipper **chưa lấy hàng** (`CHUA_GAN`, `DA_GAN`, `CHO_GIAO_LAI`). Gửi trường nào sửa trường đó, cùng tên trường và quy tắc như `POST /don-giao`. Không sửa được trạng thái, shipper hay mã vận đơn ở đây. Gửi chuỗi rỗng cho `nguoiGui`, `diaChiLay`, `ghiChu` để xóa; ba trường bắt buộc không được để rỗng.

```json
{ "diaChi": "25 Nguyễn Huệ", "tienCod": 300000 }
```

Phản hồi 200: đơn sau khi sửa.

| Lỗi | Khi nào |
|---|---|
| 400 `Không có trường nào để sửa` | Body rỗng |
| 400 `Không được để trống ...` | Xóa trường bắt buộc |
| 404 `Không tìm thấy đơn` | Mã không tồn tại |
| 409 `Shipper đã lấy hàng hoặc đơn đã kết thúc, không sửa được` | Đơn đã qua `DA_LAY_HANG`, kèm `trangThai` |

### PATCH /don-giao/:id/gan-shipper

Gán đơn `:id` cho một shipper. Máy chủ kiểm tra trong một transaction:

1. Shipper tồn tại và không ở trạng thái `NGHI`.
2. Đơn đang ở `CHUA_GAN` hoặc `CHO_GIAO_LAI`.
3. Số đơn shipper đang cầm nhỏ hơn `so_don_toi_da`.

Đạt cả ba thì đơn chuyển sang `DA_GAN` và ghi một dòng vào `lich_su_trang_thai`.

Body:

```json
{ "shipperId": 1 }
```

Phản hồi 200: đơn sau khi gán (các trường như `GET /don-giao`, có `ten_shipper` của người vừa nhận).

| Lỗi | Khi nào |
|---|---|
| 400 `Mã đơn hoặc mã shipper không hợp lệ` | `:id` hoặc `shipperId` không phải số |
| 404 `Không tìm thấy đơn` / `Không tìm thấy shipper` | Mã không tồn tại |
| 409 `Shipper đang nghỉ, không thể nhận đơn` | Shipper ở trạng thái `NGHI` |
| 409 `Đơn không ở trạng thái chờ gán` | Kèm `trangThai` hiện tại của đơn |
| 409 `Shipper đã đủ số đơn tối đa` | Kèm `dangCam` và `toiDa` |

Ví dụ lỗi 409 để app hiển thị cho điều phối:

```json
{ "loi": "Shipper đã đủ số đơn tối đa", "dangCam": 2, "toiDa": 2 }
```

### GET /shipper

Danh sách shipper kèm số đơn đang cầm, để điều phối chọn người khi gán đơn và quản lý shipper.

Phản hồi 200 (mảng):

```json
[
  {
    "id": 1,
    "ho_ten": "Nguyễn Văn An",
    "sdt": "0901234501",
    "email": "shipper1@chuotcon.vn",
    "bien_so": "59A1-11111",
    "khu_vuc_phu_trach": 1,
    "ten_khu_vuc": "Quận 1",
    "phuong_xa": "Phường Bến Thành",
    "trang_thai": "RANH",
    "so_don_toi_da": 2,
    "so_don_dang_cam": 1
  }
]
```

### POST /shipper

Thêm shipper: tạo tài khoản đăng nhập (vai trò `SHIPPER`, mật khẩu lưu dạng băm) và hồ sơ shipper trong cùng một transaction. Shipper mới ở trạng thái `RANH`.

```json
{ "email": "shipper11@chuotcon.vn", "matKhau": "123456", "hoTen": "Phan Văn Mười", "sdt": "0901234511",
  "bienSo": "59X1-123.45", "khuVucPhuTrach": 2, "soDonToiDa": 5 }
```

`soDonToiDa` không bắt buộc (mặc định 5), là số nguyên 1–50. `matKhau` 6–72 ký tự.

Phản hồi **201**: shipper vừa tạo (các trường như `GET /shipper`).

| Lỗi | Khi nào |
|---|---|
| 400 kèm `truong` | Thiếu trường, email sai, mật khẩu ngắn, `soDonToiDa` ≤ 0 |
| 400 `Khu vực không có trong danh mục` | `khuVucPhuTrach` không tồn tại |
| 409 `Email đã được dùng` / `Số điện thoại đã được dùng cho tài khoản khác` | Trùng tài khoản đã có |

### GET /shipper/:id

Chi tiết một shipper (các trường như `GET /shipper`) kèm mảng `giayTo`:

```json
{ "id": 1, "ho_ten": "Nguyễn Văn An", "trang_thai": "RANH", "so_don_toi_da": 2, "so_don_dang_cam": 1,
  "giayTo": [ { "id": 1, "loai": "GPLX", "so_giay_to": "790123456789", "anh_url": null, "ngay_het_han": "2030-05-01" } ] }
```

### PUT /shipper/:id

Sửa thông tin shipper. Gửi trường nào sửa trường đó: `hoTen`, `sdt`, `bienSo`, `khuVucPhuTrach`, `soDonToiDa`, `trangThai` (`RANH` / `BAN` / `NGHI`).

Khóa nhận đơn mới: gửi `{ "trangThai": "NGHI" }`. Hạ `soDonToiDa` hoặc chuyển `NGHI` **không** gỡ các đơn shipper đang cầm, chỉ chặn gán đơn mới.

Phản hồi 200: shipper sau khi sửa. Lỗi giống `POST /shipper`, thêm 404 `Không tìm thấy shipper`.

### POST /shipper/:id/giay-to

Thêm giấy tờ cho shipper.

```json
{ "loai": "GPLX", "soGiayTo": "790123456789", "anhUrl": "https://...", "ngayHetHan": "2030-05-01" }
```

`loai` là `CCCD`, `GPLX` hoặc `DANG_KY_XE`. `anhUrl` và `ngayHetHan` (dạng `YYYY-MM-DD`) không bắt buộc. Phản hồi **201**: giấy tờ vừa thêm.

### GET /shipper/toi/don

Các đơn shipper đang đăng nhập đang cầm (`DA_GAN`, `DA_LAY_HANG`, `DANG_GIAO`), sắp theo hạn giao gần nhất. Máy chủ lấy mã shipper từ token, app không cần và không được gửi mã shipper.

Phản hồi 200: mảng đơn, cùng các trường như `GET /don-giao` (có `phuong_xa`, không có `ten_shipper`).

### PATCH /don-giao/:id/trang-thai

Đổi trạng thái đơn. Máy chủ chỉ cho các bước chuyển sau, mỗi lần đổi đều thêm một dòng vào `lich_su_trang_thai` (không sửa dòng cũ):

| Vai trò | Từ | Sang |
|---|---|---|
| SHIPPER | `DA_GAN` | `DA_LAY_HANG` |
| SHIPPER | `DA_LAY_HANG` | `DANG_GIAO` |
| SHIPPER | `DANG_GIAO` | `THANH_CONG` hoặc `THAT_BAI` |
| DIEU_PHOI, QUAN_LY | `THAT_BAI` | `CHO_GIAO_LAI` (đơn quay về chờ gán, bỏ shipper cũ) hoặc `DA_HOAN_TRA` |
| DIEU_PHOI, QUAN_LY | `CHUA_GAN` hoặc `DA_GAN` | `DA_HUY` (hủy khi shipper chưa lấy hàng, phải ghi lý do vào `ghiChu`) |

Shipper chỉ cập nhật được đơn đang gán cho chính mình.

Body:

| Trường | Bắt buộc | Ghi chú |
|---|---|---|
| `trangThai` | Có | Trạng thái mới |
| `lyDoId` | Khi `THAT_BAI` | `id` lấy từ `GET /ly-do-that-bai` |
| `ghiChu` | Khi `DA_HUY` | Tối đa 500 ký tự. Hủy đơn phải ghi lý do |
| `anhUrl` | Khi `THANH_CONG` hoặc `THAT_BAI` | Link ảnh bằng chứng, **phải lấy từ `POST /upload/anh`** (link ảnh ở chỗ khác bị từ chối) |

Ví dụ giao thất bại:

```json
{ "trangThai": "THAT_BAI", "lyDoId": 1, "anhUrl": "https://...", "ghiChu": "Gọi 3 lần không nghe" }
```

Phản hồi 200: đơn sau khi cập nhật (các trường như `GET /don-giao`). Dòng lịch sử `THAT_BAI` lưu cả `ly_do_id`.

| Lỗi | Khi nào |
|---|---|
| 400 `Mã đơn không hợp lệ` / `Thiếu trạng thái mới` | Sai định dạng |
| 400 `Giao thất bại phải chọn lý do` / `Lý do thất bại không tồn tại` | Thiếu hoặc sai `lyDoId` |
| 400 `Phải kèm ảnh bằng chứng (anhUrl)...` | `THANH_CONG` / `THAT_BAI` mà không có `anhUrl` |
| 400 `Hủy đơn phải ghi lý do vào ghiChu` | `DA_HUY` mà `ghiChu` rỗng |
| 400 `Ghi chú không hợp lệ...` / `Đường dẫn ảnh không hợp lệ` | `ghiChu` quá dài, `anhUrl` sai |
| 400 `Ảnh bằng chứng phải tải lên qua POST /upload/anh` | `anhUrl` không phải ảnh đã upload |
| 403 `Đơn này không được gán cho bạn` | Shipper cập nhật đơn của người khác |
| 404 `Không tìm thấy đơn` | Mã đơn không tồn tại |
| 409 `Không thể chuyển trạng thái` | Bước chuyển không hợp lệ, kèm `tu`, `den`, `duocPhep` |

Ví dụ lỗi 409, app dùng `duocPhep` để biết nút nào được bấm:

```json
{ "loi": "Không thể chuyển trạng thái", "tu": "DA_GAN", "den": "THANH_CONG", "duocPhep": ["DA_LAY_HANG"] }
```

### GET /ly-do-that-bai

Danh mục lý do chuẩn để shipper chọn khi giao thất bại.

Phản hồi 200:

```json
[
  { "id": 1, "ma": "KHONG_LIEN_LAC", "mo_ta": "Không liên lạc được" },
  { "id": 2, "ma": "KHACH_TU_CHOI", "mo_ta": "Khách từ chối nhận" }
]
```

### GET /danh-muc

Gom mọi danh mục vào một lần gọi. Cần đăng nhập (vai trò nào cũng được). App dùng để đổ ô chọn và bộ lọc, hiển thị tên tiếng Việt thay cho mã.

Phản hồi 200:

```json
{
  "trangThaiDon": [ { "ma": "CHUA_GAN", "ten": "Chưa gán" }, { "ma": "DA_GAN", "ten": "Đã gán" } ],
  "trangThaiShipper": [ { "ma": "RANH", "ten": "Rảnh" }, { "ma": "BAN", "ten": "Bận" }, { "ma": "NGHI", "ten": "Nghỉ" } ],
  "lyDoThatBai": [ { "id": 1, "ma": "KHONG_LIEN_LAC", "mo_ta": "Không liên lạc được" } ],
  "khuVuc": [ { "id": 1, "ten": "Quận 1", "phuong_xa": "Bến Nghé" } ]
}
```

`trangThaiDon` đủ 9 mã, ví dụ trên chỉ trích một phần.

### POST /upload/anh

Tải ảnh bằng chứng lên kho ảnh (Supabase Storage). App **không** giữ key Supabase, mọi ảnh đi qua backend.

- Gửi dạng `multipart/form-data`, một file ở trường tên **`anh`**
- Chỉ nhận `jpg`, `png`, `webp`, tối đa **5 MB** (nên nén ảnh trước khi gửi, ví dụ `imageQuality: 70`)
- Tên file do máy chủ tự đặt

Phản hồi 200:

```json
{ "anhUrl": "https://<du-an>.supabase.co/storage/v1/object/public/anh-bang-chung/2/1795596584281-918d7454e140.jpg" }
```

| Lỗi | Khi nào |
|---|---|
| 400 `Thiếu ảnh hoặc sai định dạng...` | Không có file, hoặc file không phải ảnh |
| 400 `Ảnh vượt quá 5 MB` | Ảnh quá lớn |
| 400 `Dữ liệu ảnh không hợp lệ...` | Sai tên trường (phải là `anh`) |
| 502 `Không tải được ảnh lên kho lưu trữ` | Supabase lỗi, thử lại |
| 503 `Máy chủ chưa cấu hình lưu trữ ảnh` | Server thiếu cấu hình, báo Bình |

### GET /shipper/toi

Hồ sơ shipper đang đăng nhập, dùng để hiện công tắc "Nhận đơn" đúng trạng thái khi mở app.

Phản hồi 200:

```json
{
  "id": 1, "ho_ten": "Shipper Một", "bien_so": "59A1-11111", "khu_vuc_phu_trach": 1,
  "trang_thai": "RANH", "so_don_toi_da": 2, "nhan_don": true, "so_don_dang_cam": 2
}
```

`nhan_don` là `false` khi `trang_thai` là `NGHI`.

### PATCH /shipper/toi/trang-thai

Bật/tắt nhận đơn. Bật → `RANH`, tắt → `NGHI`. Khi đang tắt, điều phối gán đơn mới sẽ bị lỗi 409 `Shipper đang nghỉ, không thể nhận đơn`. Các đơn đang cầm vẫn giao tiếp bình thường.

Body:

```json
{ "nhanDon": false }
```

Phản hồi 200: giống `GET /shipper/toi` (đã cập nhật).

| Lỗi | Khi nào |
|---|---|
| 400 `nhanDon phải là true hoặc false` | Thiếu hoặc gửi chuỗi `"false"` thay vì `false` |
| 404 `Tài khoản chưa có hồ sơ shipper` | Tài khoản shipper chưa có dòng trong bảng `shipper` |

### GET /shipper/toi/cod?ngay=YYYY-MM-DD

COD shipper đang giữ trong một ngày (mặc định hôm nay, giờ Việt Nam). Chỉ tính đơn **giao thành công**; "ngày" là ngày đơn chuyển sang `THANH_CONG`. Kèm phiếu đối soát của ngày đó (nếu có) và 14 phiếu gần nhất.

Phản hồi 200:

```json
{
  "ngay": "2026-11-26", "tongCod": 665000, "soDon": 4, "daDoiSoat": true,
  "phieu": { "id": 1, "ngay": "2026-11-26", "tong_cod": "665000.00", "da_nop": "665000.00", "chenh_lech": "0.00", "trang_thai": "DA_KHOP" },
  "don": [ { "id": 1, "ma_van_don": "VD20261126001", "nguoi_nhan": "Hoàng Anh Thư", "phuong_xa": "Phường Bến Thành",
             "tien_cod": "150000.00", "luc_giao": "2026-11-26T01:50:00.000Z" } ],
  "lichSuDoiSoat": [ { "id": 49, "ngay": "2026-12-02", "tong_cod": "1810000.00", "da_nop": "0.00", "chenh_lech": "0.00", "trang_thai": "CHO_DOI_SOAT" } ]
}
```

`daDoiSoat` là `true` khi phiếu ngày đó đã chốt (`DA_KHOP` hoặc `CO_CHENH_LECH`). Không có đơn thì `tongCod` là 0. `ngay` sai dạng trả 400.

### GET /shipper/toi/cod/dang-giu

Tổng COD shipper **còn giữ qua mọi ngày**, dùng cho dòng "Đang giữ" trên màn hình COD. Mỗi ngày có đơn giao thành công được đối chiếu với phiếu đối soát cùng ngày:

| Phiếu của ngày đó | Còn giữ |
|---|---|
| Chưa có phiếu, hoặc `CHO_DOI_SOAT` | Toàn bộ COD ngày đó |
| `DA_KHOP` | 0 |
| `CO_CHENH_LECH` | COD ngày đó − đã nộp (nộp dư thì 0) |

Chỉ trả những ngày còn giữ > 0, mới nhất trước. Phản hồi 200:

```json
{
  "tongDangGiu": 450000, "soNgay": 3,
  "theoNgay": [
    { "ngay": "2026-12-20", "tong_cod": 80000, "so_don": 1, "phieu_id": null, "trang_thai_phieu": null, "da_nop": null, "con_giu": 80000 },
    { "ngay": "2026-12-19", "tong_cod": 250000, "so_don": 2, "phieu_id": 61, "trang_thai_phieu": "CHO_DOI_SOAT", "da_nop": 0, "con_giu": 250000 },
    { "ngay": "2026-12-18", "tong_cod": 300000, "so_don": 3, "phieu_id": 58, "trang_thai_phieu": "CO_CHENH_LECH", "da_nop": 180000, "con_giu": 120000 }
  ]
}
```

Không còn giữ đồng nào thì `{ "tongDangGiu": 0, "soNgay": 0, "theoNgay": [] }`. Chỉ vai trò `SHIPPER` gọi được.

### Đối soát COD (chỉ QUAN_LY)

Trạng thái phiếu: `CHO_DOI_SOAT` → `DA_KHOP` (nộp đủ) hoặc `CO_CHENH_LECH`. Mỗi shipper mỗi ngày một phiếu. Mọi ngày trả về dạng chuỗi `YYYY-MM-DD`.

**GET /doi-soat?shipper=&ngay=&trangThai=** — danh sách phiếu mới nhất trước, mỗi phiếu kèm `ten_shipper`:

```json
[ { "id": 1, "shipper_id": 1, "ngay": "2026-11-26", "tong_cod": "665000.00", "da_nop": "665000.00",
    "chenh_lech": "0.00", "trang_thai": "DA_KHOP", "ten_shipper": "Nguyễn Văn An" } ]
```

**GET /doi-soat/:id** — một phiếu, kèm `don` (các đơn thành công của ngày đó) và `tongCodTinhLai` (tổng COD tính tại lúc xem).

**POST /doi-soat** — lập phiếu cho một shipper một ngày. Máy chủ tự cộng `tong_cod`, app không gửi số tiền.

```json
{ "shipperId": 1, "ngay": "2026-12-14" }
```

Phản hồi **201**: phiếu `CHO_DOI_SOAT`, `da_nop` và `chenh_lech` là 0. Lỗi: 400 (ngày sai dạng hoặc ngày chưa tới), 404 (không có shipper), 409 `Shipper đã có phiếu đối soát cho ngày này` (kèm `phieuId`).

**POST /doi-soat/:id/xac-nhan** — chốt phiếu với số tiền shipper thực nộp:

```json
{ "daNop": 280000 }
```

Máy chủ tính lại `tong_cod` tại lúc chốt, rồi `chenh_lech = daNop − tong_cod`: bằng 0 → `DA_KHOP`, khác 0 → `CO_CHENH_LECH` (âm là nộp thiếu). Phản hồi 200: phiếu sau khi chốt.

| Lỗi | Khi nào |
|---|---|
| 400 `Số tiền đã nộp phải là số từ 0 trở lên` | Thiếu `daNop` hoặc số âm |
| 404 `Không tìm thấy phiếu đối soát` | Mã không tồn tại |
| 409 `Phiếu đã chốt, không xác nhận lại được` | Phiếu không còn `CHO_DOI_SOAT` |

### GET /bao-cao/hieu-suat?tu=YYYY-MM-DD&den=YYYY-MM-DD

Báo cáo theo khu vực cho các đơn có **hạn giao** trong khoảng ngày (giờ Việt Nam), bỏ đơn đã hủy. Không truyền thì lấy 7 ngày gần nhất. Khoảng tối đa 92 ngày.

Công thức (nhóm tự định nghĩa vì đề không ghi rõ):
- `ty_le_thanh_cong` (%) = `thanh_cong` / (`thanh_cong` + `that_bai`). `that_bai` là đơn đang ở `THAT_BAI`, `CHO_GIAO_LAI` hoặc `DA_HOAN_TRA`. Mẫu số 0 thì trả `null`.
- `thoi_gian_tb_phut` = trung bình số phút từ lần `DA_LAY_HANG` đầu tiên tới lúc `THANH_CONG`.
- `tre_hen` = đơn thành công sau hạn giao, hoặc chưa kết thúc mà đã quá hạn.

Phản hồi 200:

```json
{
  "tu": "2026-11-26", "den": "2026-12-02",
  "tong": { "tong_don": 194, "thanh_cong": 137, "that_bai": 23, "dang_xu_ly": 34, "tre_hen": 57,
            "cod_thanh_cong": 60135000, "thoi_gian_tb_phut": 81, "ty_le_thanh_cong": 85.6 },
  "theoKhuVuc": [ { "khu_vuc_id": 1, "ten_khu_vuc": "Quận 1", "phuong_xa": "Phường Bến Thành", "tong_don": 24,
                    "thanh_cong": 17, "that_bai": 3, "dang_xu_ly": 4, "thoi_gian_tb_phut": 78, "tre_hen": 5,
                    "cod_thanh_cong": 4625000, "ty_le_thanh_cong": 85 } ]
}
```

| Lỗi | Khi nào |
|---|---|
| 400 `tu và den phải có dạng YYYY-MM-DD` | Sai định dạng hoặc ngày không có thật (30/02) |
| 400 `Khoảng ngày sai: tu lớn hơn den` | `tu` sau `den` |
| 400 `Khoảng ngày tối đa 92 ngày` | Khoảng quá dài |

---

## 6. Luồng giao hàng cho app shipper (Flutter)

1. `POST /auth/dang-nhap` → lưu `token`
   - `GET /shipper/toi` → hiện công tắc "Nhận đơn" theo `nhan_don`; gạt công tắc gọi `PATCH /shipper/toi/trang-thai`
2. `GET /shipper/toi/don` → danh sách đơn
3. Bấm "Đã lấy hàng": `PATCH /don-giao/:id/trang-thai` với `{ "trangThai": "DA_LAY_HANG" }`
4. Bấm "Bắt đầu giao": `{ "trangThai": "DANG_GIAO" }`
5. Giao xong (bắt buộc có ảnh, thiếu ảnh máy chủ trả 400):
   - Chụp ảnh → `POST /upload/anh` → nhận `anhUrl`
   - Thành công: `{ "trangThai": "THANH_CONG", "anhUrl": "..." }`
   - Thất bại: lấy lý do từ `GET /ly-do-that-bai` cho chọn, rồi gửi `{ "trangThai": "THAT_BAI", "lyDoId": 1, "anhUrl": "...", "ghiChu": "..." }`
6. Màn hình "COD của tôi": `GET /shipper/toi/cod?ngay=YYYY-MM-DD`

Gợi ý code upload (gói `http` và `image_picker`):

```dart
final anh = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
if (anh == null) return;
final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload/anh'))
  ..headers['Authorization'] = 'Bearer $token'
  ..files.add(await http.MultipartFile.fromPath('anh', anh.path,
      contentType: MediaType('image', 'jpeg')));   // MediaType từ gói http_parser
final res = await http.Response.fromStream(await req.send());
final anhUrl = jsonDecode(res.body)['anhUrl'];
```

Phải ghi rõ `contentType`, vì nếu không, một số máy gửi ảnh dạng `application/octet-stream` và máy chủ sẽ từ chối.

---

## 7. Luồng đối soát COD cho app Admin

1. `GET /shipper` → chọn shipper, chọn ngày
2. `GET /doi-soat?shipper=1&ngay=2026-12-14` → đã có phiếu thì mở phiếu đó
3. Chưa có: `POST /doi-soat` với `{ "shipperId": 1, "ngay": "2026-12-14" }` → máy chủ trả `tong_cod` phải nộp
4. Nhập số tiền shipper nộp → `POST /doi-soat/:id/xac-nhan` với `{ "daNop": 280000 }` → hiện `trang_thai` và `chenh_lech`
