# Phân tích nghiệp vụ: Hệ thống điều phối giao hàng chặng cuối nội thành

**Học phần:** INT4211 · **Đề:** 6 · **Nhóm:** Chuột Con
**Backend đã triển khai:** https://chuot-con-backend.onrender.com (thử nhanh: `/health`)

Tài liệu này tóm tắt phân tích nghiệp vụ của nhóm: tác nhân, use case kèm luồng chính và luồng lỗi, vòng đời đơn hàng, quy tắc nghiệp vụ, cơ sở dữ liệu, màn hình của hai app, API và mức độ hoàn thành.
Bản đặc tả đầy đủ (Word/PDF) và sơ đồ gốc nằm trong thư mục [`use-case/`](../use-case/).

| Thành viên | MSSV | Phụ trách |
|---|---|---|
| Nguyễn Trọng Bình (trưởng nhóm) | 231A010044 | Backend Node.js, triển khai Render, tích hợp API |
| Nguyễn Quang Đại Hưng | 201A290025 | Cơ sở dữ liệu, ERD, dữ liệu mẫu |
| Trần Phạm Xuân Thành | 231A010584 | App Admin (Android, Java + XML) |
| Lê Hoàng Anh Kiệt | 241A030192 | App Shipper (Flutter) |
| Nguyễn Thị Thanh Triều | 231A310126 | Đặc tả use case, kiểm thử, tài liệu |

---

## 1. Bối cảnh và mục tiêu

Các đơn vị giao hàng nhỏ ở TP.HCM thường điều phối qua nhóm chat. Cách làm này gây ra ba vấn đề:

1. **Bỏ sót đơn:** không có danh sách đơn chưa gán, nên đơn bị trôi trong tin nhắn.
2. **Shipper quá tải:** người điều phối không biết mỗi shipper đang cầm bao nhiêu đơn.
3. **Không truy được trách nhiệm:** khi có tranh chấp (giao thất bại, thiếu tiền COD), không biết ai đổi trạng thái lúc nào.

Hệ thống giải quyết bằng một **bàn điều phối** (app Android) cho người điều phối và một **app shipper** (Flutter). Hai app dùng chung một backend. Backend giữ toàn bộ quy tắc nghiệp vụ: app có ẩn nút thì backend vẫn kiểm tra lại.

**Ngoài phạm vi:** khách hàng và cửa hàng không có app riêng. Đơn do người điều phối nhập.

## 2. Tác nhân

| Tác nhân | Mã vai trò | Dùng | Trách nhiệm | Giới hạn quyền |
|---|---|---|---|---|
| Quản lý | `QUAN_LY` | App Admin (Android) | Mọi việc của điều phối, thêm: quản lý shipper và giấy tờ, đối soát COD, xem báo cáo | Không sửa hoặc xóa lịch sử trạng thái |
| Người điều phối | `DIEU_PHOI` | App Admin (Android) | Tạo / sửa / hủy đơn, gán đơn, theo dõi, xử lý thất bại, xem danh sách shipper | Không thêm / sửa shipper, không đối soát COD, không xem báo cáo (backend trả 403) |
| Shipper | `SHIPPER` | App Shipper (Flutter) | Bật/tắt nhận đơn, xem đơn được gán, mở bản đồ, cập nhật trạng thái, gửi ảnh bằng chứng, xem COD | Chỉ xem và cập nhật đơn đang gán cho chính mình |
| Google Maps | (hệ thống ngoài) | Được app Shipper gọi | Nhận địa chỉ và mở chỉ đường | Chỉ nhận địa chỉ được truyền sang |

Supabase Storage (lưu ảnh) và PostgreSQL là thành phần kỹ thuật, không phải tác nhân.

## 3. Sơ đồ use case

| Sơ đồ | File |
|---|---|
| Tổng quan | [use-case-tong-quan.svg](../use-case/diagrams/use-case-tong-quan.svg) |
| Chi tiết Người điều phối (`«include»` UC-03, UC-05 khi gán đơn) | [use-case-dieu-phoi.svg](../use-case/diagrams/use-case-dieu-phoi.svg) |
| Chi tiết Shipper (`«include»` UC-17 khi kết thúc giao) | [use-case-shipper.svg](../use-case/diagrams/use-case-shipper.svg) |

![Sơ đồ use case tổng quan](../use-case/diagrams/use-case-tong-quan.svg)

### Danh mục use case

| Mã | Use case | Tác nhân | App | Mục tiêu |
|---|---|---|---|---|
| UC-01 | Đăng nhập | Điều phối, Shipper | Cả hai | Xác thực và cấp quyền đúng vai trò |
| UC-02 | Tạo, sửa và hủy đơn | Điều phối | Admin | Ghi nhận đơn mới, sửa trước khi giao |
| UC-03 | Xem và lọc đơn chưa gán | Điều phối | Admin | Lọc theo phường/xã và trọng lượng |
| UC-04 | Quản lý tài khoản shipper | Điều phối | Admin | Hồ sơ, giấy tờ, khu vực, giới hạn số đơn |
| UC-05 | Xem tải hiện tại của shipper | Điều phối | Admin | Biết số đơn đang cầm trước khi gán |
| UC-06 | Gán đơn cho shipper | Điều phối | Admin | Gán cho shipper còn khả năng nhận |
| UC-07 | Theo dõi đơn trong ngày | Điều phối | Admin | Xem trạng thái toàn bộ đơn trên một màn hình |
| UC-08 | Xem đơn được giao | Shipper | Shipper | Danh sách đơn của mình, sắp theo thứ tự gợi ý |
| UC-09 | Xem chi tiết đơn và mở Google Maps | Shipper, Google Maps | Shipper | Địa chỉ, người nhận, COD, ghi chú, chỉ đường |
| UC-10 | Cập nhật đã lấy hàng và đang giao | Shipper | Shipper | Ghi nhận tiến độ |
| UC-11 | Xác nhận giao thành công | Shipper | Shipper | Kết thúc đơn, ghi nhận COD |
| UC-12 | Báo giao thất bại | Shipper | Shipper | Ghi lý do và ảnh |
| UC-13 | Xử lý đơn giao thất bại | Điều phối | Admin | Quyết định giao lại hoặc hoàn trả |
| UC-14 | Xem COD đang giữ | Shipper | Shipper | Tổng COD cần nộp và lịch sử đối soát |
| UC-15 | Đối soát COD | Điều phối | Admin | So COD hệ thống với số thực nộp |
| UC-16 | Xem báo cáo | Điều phối | Admin | Tỷ lệ thành công, thời gian giao TB, đơn trễ theo khu vực |
| UC-17 | Cung cấp bằng chứng giao hàng | Shipper | Shipper | Ảnh hợp lệ gắn với lần giao |
| UC-18 | Bật/tắt nhận đơn | Shipper | Shipper | Shipper báo đang nhận đơn hoặc đang nghỉ |

> UC-18 được bổ sung khi làm backend vì đề yêu cầu "bật/tắt trạng thái nhận đơn". Bản Word sẽ cập nhật theo.

## 4. Mô tả use case

Mỗi use case ghi: tiền điều kiện, luồng chính, luồng lỗi hoặc luồng thay thế (kèm mã HTTP backend trả về), API và màn hình dùng.
Mã lỗi chung cho mọi API cần đăng nhập: **401** khi thiếu hoặc sai token, **403** khi sai vai trò.

<details>
<summary><b>UC-01 · Đăng nhập</b> (Điều phối, Shipper)</summary>

- **Tiền điều kiện:** tài khoản đã tồn tại.
- **Luồng chính:**
  1. Người dùng nhập email và mật khẩu.
  2. App gửi `POST /auth/dang-nhap`.
  3. Backend so mật khẩu với `mat_khau_hash` (bcrypt).
  4. Backend trả JWT (hạn 7 ngày) chứa `id` và `vaiTro`.
  5. App lưu token và mở màn hình theo vai trò. App Shipper từ chối tài khoản không phải `SHIPPER`.
- **Luồng lỗi:**
  - Thiếu email hoặc mật khẩu → **400**.
  - Sai email **hoặc** sai mật khẩu → **401** với cùng một thông báo, không lộ email nào đã tồn tại.
  - Token hết hạn ở các màn hình sau → **401**, app đưa về màn đăng nhập.
- **Sau cùng:** mọi API sau đó đọc định danh từ token, không nhận mã người dùng từ app.
- **API:** `POST /auth/dang-nhap` · **Màn hình:** Admin `LoginActivity`, Shipper `dang_nhap_screen`
</details>

<details>
<summary><b>UC-02 · Tạo, sửa và hủy đơn</b> (Điều phối)</summary>

- **Tiền điều kiện:** đã đăng nhập vai trò Điều phối.
- **Luồng chính:**
  1. Nhập người nhận, SĐT, địa chỉ, phường/xã, trọng lượng, tiền COD, hạn giao, ghi chú.
  2. Backend kiểm tra trường bắt buộc, `trong_luong > 0`, `tien_cod ≥ 0`, phường/xã có trong danh mục khu vực.
  3. Đơn được lưu ở trạng thái **Chưa gán** và ghi dòng lịch sử đầu tiên.
  4. Được sửa khi shipper chưa lấy hàng.
  5. Hủy đơn khi còn Chưa gán hoặc Đã gán: nhập lý do, xác nhận, đơn chuyển **Đã hủy** và thêm dòng lịch sử.
- **Luồng lỗi:**
  - Dữ liệu thiếu hoặc sai → **400**, app giữ màn hình và chỉ ra trường cần sửa.
  - Hủy hoặc sửa sau khi đã lấy hàng → **409**.
  - Không có API xóa cứng đơn (BR-08).
- **API:** `POST /don-giao`, `PUT /don-giao/:id`, `PATCH /don-giao/:id/trang-thai` (`DA_HUY`) · **Màn hình:** Admin "Tạo/Sửa đơn"
</details>

<details>
<summary><b>UC-03 · Xem và lọc đơn chưa gán</b> (Điều phối)</summary>

- **Tiền điều kiện:** đã đăng nhập vai trò Điều phối.
- **Luồng chính:**
  1. App gọi `GET /don-giao?trangThai=CHUA_GAN`.
  2. Hiển thị mã vận đơn, người nhận, địa chỉ, phường/xã, trọng lượng, COD.
  3. Người điều phối lọc theo phường/xã và khoảng trọng lượng (chip "< 2 kg", "2–5 kg"...).
  4. Chọn một đơn để gán (UC-06).
- **Luồng thay thế:**
  - Không có kết quả → danh sách trống, có nút xóa bộ lọc.
  - Mất mạng → giữ bộ lọc để thử lại.
- **API:** `GET /don-giao?trangThai=&phuongXa=&shipper=` · **Màn hình:** Admin `MainActivity` (bàn điều phối)
</details>

<details>
<summary><b>UC-04 · Quản lý tài khoản shipper</b> (Điều phối)</summary>

- **Tiền điều kiện:** đã đăng nhập vai trò Điều phối.
- **Luồng chính:**
  1. Xem danh sách shipper với trạng thái Rảnh / Bận / Nghỉ.
  2. Thêm shipper: họ tên, SĐT, email, biển số, khu vực phụ trách, `so_don_toi_da`.
  3. Thêm giấy tờ (CCCD, GPLX, đăng ký xe) kèm ảnh và ngày hết hạn.
  4. Sửa thông tin hoặc giới hạn số đơn. Khóa nhận đơn mới khi cần.
- **Luồng lỗi:**
  - Email hoặc SĐT trùng → **409**.
  - `so_don_toi_da ≤ 0` → **400**.
  - Shipper còn đơn đang cầm thì chỉ khóa nhận đơn mới, các đơn đang giữ vẫn giữ nguyên.
- **API:** `GET /shipper`, `POST /shipper`, `PUT /shipper/:id` · **Màn hình:** Admin "Quản lý shipper"
</details>

<details>
<summary><b>UC-05 · Xem tải hiện tại của shipper</b> (Điều phối)</summary>

- **Luồng chính:**
  1. Backend đếm số đơn đang cầm của từng shipper: các đơn ở `DA_GAN`, `DA_LAY_HANG` hoặc `DANG_GIAO`.
  2. App hiện "đang cầm / tối đa" (ví dụ 3/5) và khu vực phụ trách.
  3. Shipper đã đủ đơn hoặc đang Nghỉ được đánh dấu "Không thể nhận thêm".
- **Lưu ý:** số trên app chỉ để tham khảo. Backend **đếm lại** ngay lúc gán (UC-06).
- **API:** `GET /shipper` (trả `so_don_dang_cam`, `so_don_toi_da`, `trang_thai`) · **Màn hình:** dialog chọn shipper trong `MainActivity`
</details>

<details>
<summary><b>UC-06 · Gán đơn cho shipper</b> (Điều phối) ⭐ điểm nhấn</summary>

- **Tiền điều kiện:** đơn ở **Chưa gán** hoặc **Chờ giao lại**. Shipper không ở trạng thái Nghỉ.
- **Luồng chính** (tất cả trong **một giao dịch**):
  1. Khóa dòng shipper bằng `SELECT ... FOR UPDATE`.
  2. Khóa dòng đơn và kiểm tra đơn còn được gán.
  3. Đếm số đơn shipper đang cầm và so với `so_don_toi_da`.
  4. Còn chỗ thì cập nhật `shipper_id` và chuyển đơn sang **Đã gán**.
  5. Thêm dòng lịch sử ghi đơn, trạng thái, thời điểm, người gán.
  6. COMMIT. Đơn xuất hiện trong danh sách của shipper (UC-08).
- **Luồng lỗi:**
  - Mã đơn hoặc mã shipper không hợp lệ → **400**.
  - Không tìm thấy đơn hoặc shipper → **404**.
  - Shipper đang nghỉ → **409** "Shipper đang nghỉ, không thể nhận đơn".
  - Đơn đã được người khác gán → **409** "Đơn không ở trạng thái chờ gán", trả kèm trạng thái hiện tại.
  - Shipper đủ đơn → **409** "Shipper đã đủ số đơn tối đa", trả kèm `{ dangCam, toiDa }`.
  - Lỗi giữa chừng → ROLLBACK toàn bộ, không có dữ liệu dở dang.
- **API:** `PATCH /don-giao/:id/gan-shipper` · **Màn hình:** dialog chọn shipper trong `MainActivity`
</details>

<details>
<summary><b>UC-07 · Theo dõi đơn trong ngày</b> (Điều phối)</summary>

- **Luồng chính:**
  1. Mở màn hình theo dõi, chọn trạng thái hoặc shipper.
  2. Backend trả danh sách đơn kèm tên shipper.
  3. App hiện trạng thái mới nhất bằng màu theo nhóm: đang chạy, thành công, thất bại.
  4. Chọn một đơn để xem toàn bộ lịch sử: ai đổi trạng thái, lúc nào, ghi chú, ảnh.
- **Luồng thay thế:** không có đơn phù hợp → danh sách trống.
- **API:** `GET /don-giao?trangThai=&shipper=`, `GET /don-giao/:id` (kèm lịch sử) · **Màn hình:** Admin `TheoDoiDonActivity`
</details>

<details>
<summary><b>UC-08 · Xem đơn được giao</b> (Shipper)</summary>

- **Luồng chính:**
  1. Backend lấy định danh shipper **từ JWT**.
  2. Chỉ trả các đơn đang cầm của shipper đó (`DA_GAN`, `DA_LAY_HANG`, `DANG_GIAO`).
  3. Sắp theo hạn giao gần nhất (thứ tự gợi ý). Bản mở rộng: sắp theo khoảng cách bằng thuật toán tham lam.
  4. Chọn đơn để xem chi tiết (UC-09).
- **Luồng thay thế:**
  - Danh sách trống → báo "chưa được phân công đơn".
  - Token hết hạn → **401**, app đưa về màn đăng nhập.
- **API:** `GET /shipper/toi/don` · **Màn hình:** Shipper `ds_don_screen`
</details>

<details>
<summary><b>UC-09 · Xem chi tiết đơn và mở Google Maps</b> (Shipper, Google Maps)</summary>

- **Luồng chính:**
  1. Hiện người nhận, SĐT, địa chỉ, tiền COD, ghi chú, hạn giao, trạng thái.
  2. Shipper bấm "Chỉ đường".
  3. App mở Google Maps bằng **chữ địa chỉ** (`https://www.google.com/maps/dir/?api=1&destination=<địa chỉ>`), để Google Maps tự tìm đúng số nhà.
  4. Màn hình "Bản đồ giao hàng" trong app (OpenStreetMap) hiện điểm giao gần đúng theo tên đường và vị trí hiện tại của shipper, chỉ để hình dung đường đi.
- **Luồng thay thế:** máy không có Google Maps → mở bằng trình duyệt.
- **Giả định của nhóm:** bản đồ trong app tra tọa độ từ địa chỉ nên chỉ chính xác tới đoạn đường; chỉ đường chính xác luôn đi qua Google Maps.
- **API:** dữ liệu lấy từ `GET /shipper/toi/don` · **Màn hình:** Shipper `chi_tiet_don_screen`, `ban_do_don_screen`
</details>

<details>
<summary><b>UC-10 · Cập nhật đã lấy hàng và đang giao</b> (Shipper)</summary>

- **Tiền điều kiện:** đơn thuộc shipper đang đăng nhập.
- **Luồng chính:**
  1. Đơn ở Đã gán → shipper bấm "Đã lấy hàng" → `DA_LAY_HANG`.
  2. Đơn ở Đã lấy hàng → shipper bấm "Bắt đầu giao" → `DANG_GIAO`.
  3. Backend khóa dòng đơn, kiểm tra quyền và thứ tự, cập nhật, thêm lịch sử. Tất cả trong một giao dịch.
- **Luồng lỗi:**
  - Đơn của shipper khác → **403** "Đơn này không được gán cho bạn".
  - Sai thứ tự (ví dụ nhảy thẳng từ Đã gán sang Thành công) → **409**, trả `{ tu, den, duocPhep }` để app biết các bước hợp lệ.
- **API:** `PATCH /don-giao/:id/trang-thai` · **Màn hình:** nút cập nhật trong `chi_tiet_don_screen`
</details>

<details>
<summary><b>UC-11 · Xác nhận giao thành công</b> (Shipper)</summary>

- **Tiền điều kiện:** đơn đang ở **Đang giao**.
- **Luồng chính:**
  1. Chụp ảnh bằng chứng (UC-17) và nhận lại `anhUrl`.
  2. Gửi `trangThai = THANH_CONG` kèm `anhUrl`.
  3. Backend kiểm tra ảnh là ảnh đã tải qua máy chủ, chuyển trạng thái, ghi lịch sử kèm `anh_url`.
  4. Tiền COD của đơn được tính vào "COD đang giữ" của shipper (UC-14).
- **Luồng lỗi:**
  - Thiếu ảnh hoặc tải ảnh lỗi → chưa hoàn tất, cho thử lại.
  - Link ảnh không phải từ kho của hệ thống → **400**.
  - Đơn đã kết thúc → **409**.
- **API:** `POST /upload/anh` → `PATCH /don-giao/:id/trang-thai` · **Màn hình:** `chi_tiet_don_screen`
</details>

<details>
<summary><b>UC-12 · Báo giao thất bại</b> (Shipper)</summary>

- **Tiền điều kiện:** đơn đang ở **Đang giao**.
- **Luồng chính:**
  1. App tải danh mục lý do (`GET /ly-do-that-bai`): không liên lạc được, khách từ chối, sai địa chỉ...
  2. Shipper chọn lý do, nhập ghi chú nếu cần.
  3. Chụp ảnh bằng chứng (UC-17).
  4. Gửi `trangThai = THAT_BAI`, `lyDoId`, `ghiChu`, `anhUrl`.
  5. Backend ghi lịch sử với ghi chú dạng `[MA_LY_DO] mô tả - ghi chú` và ảnh.
  6. Đơn xuất hiện trong danh sách cần xử lý của điều phối (UC-13).
- **Luồng lỗi:**
  - Không chọn lý do → **400** "Giao thất bại phải chọn lý do".
  - Lý do không có trong danh mục → **400**.
  - Ghi chú dài hơn 500 ký tự → **400**.
- **API:** `GET /ly-do-that-bai`, `POST /upload/anh`, `PATCH /don-giao/:id/trang-thai` · **Màn hình:** `chi_tiet_don_screen` (hộp chọn lý do)
</details>

<details>
<summary><b>UC-13 · Xử lý đơn giao thất bại</b> (Điều phối)</summary>

- **Tiền điều kiện:** đơn ở **Giao thất bại**.
- **Luồng chính:**
  1. Xem lý do, ghi chú, ảnh minh chứng và lịch sử của đơn.
  2. Chọn **Giao lại** → `CHO_GIAO_LAI`. Backend gỡ shipper cũ để đơn quay lại hàng chờ gán (UC-06), có thể gán cho shipper cũ hoặc mới.
  3. Hoặc chọn **Hoàn trả** → `DA_HOAN_TRA`, đơn kết thúc.
  4. Backend thêm dòng lịch sử ghi người quyết định.
- **Luồng lỗi:** đơn vừa được người khác xử lý → **409**, app tải lại trạng thái mới nhất.
- **API:** `GET /don-giao?trangThai=THAT_BAI`, `GET /don-giao/:id`, `PATCH /don-giao/:id/trang-thai` · **Màn hình:** Admin "Đơn thất bại"
</details>

<details>
<summary><b>UC-14 · Xem COD đang giữ</b> (Shipper)</summary>

- **Luồng chính:**
  1. Chọn ngày.
  2. Backend cộng `tien_cod` của các đơn **giao thành công** trong ngày chưa đối soát.
  3. Hiện tổng tiền, danh sách đơn và lịch sử các phiếu đối soát trước đó, kèm chênh lệch nếu có.
- **Luồng thay thế:** không có COD → hiện 0.
- **API:** `GET /shipper/toi/cod?ngay=` (theo ngày), `GET /shipper/toi/cod/dang-giu` (tổng còn giữ qua các ngày chưa nộp đủ) · **Màn hình:** Shipper "COD của tôi"
</details>

<details>
<summary><b>UC-15 · Đối soát COD</b> (Điều phối)</summary>

- **Tiền điều kiện:** shipper có đơn COD giao thành công trong ngày.
- **Luồng chính:**
  1. Chọn shipper và ngày. Backend tính `tong_cod` phải nộp.
  2. Nhập số tiền thực nộp (`da_nop`).
  3. Backend tính `chenh_lech = da_nop − tong_cod`.
  4. Chênh lệch bằng 0 → **Đã khớp**. Khác 0 → **Có chênh lệch**.
  5. Lưu phiếu. Lúc chốt, backend tính lại `tong_cod` để không sót đơn giao sau khi lập phiếu.
- **Luồng lỗi:**
  - Số tiền âm → **400**.
  - Lập phiếu lần hai cho cùng shipper và ngày → **409** (`UNIQUE (shipper_id, ngay)`).
  - Phiếu đã chốt → **409**, không xác nhận lại được.
- **Ngoài phạm vi phiên bản này:** mở lại phiếu đã chốt và lưu tên người xác nhận (bảng `doi_soat_cod` chưa có cột cho hai thông tin này).
- **API:** `GET /doi-soat?shipper=&ngay=`, `POST /doi-soat`, `POST /doi-soat/:id/xac-nhan` · **Màn hình:** Admin "Đối soát COD"
</details>

<details>
<summary><b>UC-16 · Xem báo cáo</b> (Điều phối)</summary>

- **Luồng chính:**
  1. Chọn khoảng ngày `tu`–`den`.
  2. Backend lấy các đơn có **hạn giao** trong khoảng ngày (giờ Việt Nam), bỏ đơn đã hủy, rồi tổng hợp theo khu vực:
     - Tỷ lệ giao thành công = số đơn `THANH_CONG` / (số đơn `THANH_CONG` + số đơn giao thất bại). Đơn giao thất bại là đơn đang ở `THAT_BAI`, `CHO_GIAO_LAI` hoặc `DA_HOAN_TRA`. Mẫu số bằng 0 thì trả `null`.
     - Thời gian giao trung bình (phút) = từ lần `DA_LAY_HANG` đầu tiên đến lúc `THANH_CONG`, lấy từ bảng lịch sử.
     - Đơn trễ hẹn = đơn có thời điểm `THANH_CONG` sau `han_giao`, hoặc chưa kết thúc mà đã quá `han_giao`.
     - Không truyền ngày thì lấy 7 ngày gần nhất; khoảng tối đa 92 ngày.
  3. App hiện số liệu và biểu đồ.
- **Luồng thay thế:**
  - Khoảng ngày sai (`tu > den`), ngày không có thật hoặc quá 92 ngày → **400**.
  - Không có dữ liệu → hiện 0.
- **Giả định của nhóm:** công thức ở bước 2 do nhóm tự định nghĩa vì đề không ghi rõ.
- **API:** `GET /bao-cao/hieu-suat?tu=&den=` · **Màn hình:** Admin "Báo cáo"
</details>

<details>
<summary><b>UC-17 · Cung cấp bằng chứng giao hàng</b> (Shipper)</summary>

- **Kích hoạt:** được gọi bởi UC-11 hoặc UC-12.
- **Luồng chính:**
  1. Shipper chụp ảnh bằng camera (nén chất lượng khoảng 70%).
  2. App gửi `multipart/form-data` với trường `anh`.
  3. Backend kiểm tra định dạng (jpg/png/webp) và dung lượng (≤ 5 MB), lưu vào Supabase Storage theo đường dẫn `<mã người dùng>/<thời điểm>-<chuỗi ngẫu nhiên>`.
  4. Backend trả `anhUrl` để UC-11 hoặc UC-12 gửi kèm.
- **Luồng lỗi:**
  - Sai định dạng hoặc thiếu ảnh → **400**.
  - Ảnh quá 5 MB → **400** "Ảnh vượt quá 5 MB".
  - Kho lưu trữ lỗi → **502**, app cho thử lại.
  - Máy chủ chưa cấu hình kho → **503**.
- **Bảo mật:** khóa Supabase chỉ nằm trên backend. App không giữ khóa nào và không tự tải ảnh lên kho.
- **API:** `POST /upload/anh` · **Màn hình:** `chi_tiet_don_screen`
</details>

<details>
<summary><b>UC-18 · Bật/tắt nhận đơn</b> (Shipper)</summary>

- **Luồng chính:**
  1. App gọi `GET /shipper/toi` để hiện công tắc theo `nhan_don`, kèm số đơn đang cầm.
  2. Shipper gạt công tắc, app gửi `{ nhanDon: true | false }`.
  3. Bật → trạng thái `RANH`. Tắt → `NGHI`.
  4. Shipper đang `NGHI` thì điều phối **không gán được** đơn mới (UC-06 trả 409). Đơn đang cầm vẫn giao tiếp bình thường.
- **Luồng lỗi:**
  - `nhanDon` không phải true/false → **400**.
  - Tài khoản chưa có hồ sơ shipper → **404**.
- **API:** `GET /shipper/toi`, `PATCH /shipper/toi/trang-thai` · **Màn hình:** công tắc trên `ds_don_screen`
</details>

## 5. Vòng đời đơn hàng

```mermaid
stateDiagram-v2
    [*] --> CHUA_GAN : Điều phối tạo đơn
    CHUA_GAN --> DA_GAN : Điều phối gán (kiểm tra giới hạn)
    CHUA_GAN --> DA_HUY : Điều phối hủy
    DA_GAN --> DA_HUY : Điều phối hủy
    DA_GAN --> DA_LAY_HANG : Shipper lấy hàng
    DA_LAY_HANG --> DANG_GIAO : Shipper bắt đầu giao
    DANG_GIAO --> THANH_CONG : Shipper xác nhận [ảnh]
    DANG_GIAO --> THAT_BAI : Shipper báo thất bại [lý do + ảnh]
    THAT_BAI --> CHO_GIAO_LAI : Điều phối chọn giao lại (gỡ shipper)
    THAT_BAI --> DA_HOAN_TRA : Điều phối chọn hoàn trả
    CHO_GIAO_LAI --> DA_GAN : Điều phối gán lại
    THANH_CONG --> [*]
    DA_HOAN_TRA --> [*]
    DA_HUY --> [*]
```

Backend giữ bảng chuyển trạng thái theo vai trò. Bước chuyển không có trong bảng bị trả **409**.

| Từ | Sang | Ai được làm | API |
|---|---|---|---|
| `CHUA_GAN`, `CHO_GIAO_LAI` | `DA_GAN` | Điều phối | `PATCH /don-giao/:id/gan-shipper` |
| `CHUA_GAN`, `DA_GAN` | `DA_HUY` | Điều phối | `PATCH /don-giao/:id/trang-thai`, bắt buộc ghi lý do |
| `DA_GAN` | `DA_LAY_HANG` | Shipper được gán | `PATCH /don-giao/:id/trang-thai` |
| `DA_LAY_HANG` | `DANG_GIAO` | Shipper được gán | như trên |
| `DANG_GIAO` | `THANH_CONG` / `THAT_BAI` | Shipper được gán | như trên |
| `THAT_BAI` | `CHO_GIAO_LAI` / `DA_HOAN_TRA` | Điều phối | như trên |

"Đơn đang cầm" của shipper gồm các đơn ở `DA_GAN`, `DA_LAY_HANG` và `DANG_GIAO`. Con số này được dùng để so với `so_don_toi_da`.

Trạng thái shipper: `RANH` (nhận đơn), `BAN` (đang giao), `NGHI` (không nhận đơn mới).

## 6. Quy tắc nghiệp vụ

| Mã | Quy tắc | Backend thực thi bằng |
|---|---|---|
| BR-01 | Mọi API nghiệp vụ cần JWT hợp lệ. Backend kiểm tra vai trò, không chỉ dựa vào app ẩn nút. App Admin có 2 vai trò `QUAN_LY` và `DIEU_PHOI` thấy chức năng khác nhau | middleware `xacThuc` và `choPhep(vaiTro)`, nhóm `DIEU_HANH = [DIEU_PHOI, QUAN_LY]` |
| BR-02 | Mật khẩu chỉ lưu dạng băm. Đăng nhập sai không cho biết sai email hay sai mật khẩu | bcrypt, thông báo 401 giống nhau |
| BR-03 | Đơn mới luôn ở trạng thái Chưa gán | giá trị mặc định cột `trang_thai` |
| BR-04 | **Không gán vượt `so_don_toi_da`**, kể cả khi gọi API trực tiếp bằng Postman hoặc hai người gán cùng lúc | giao dịch + `SELECT ... FOR UPDATE` trên dòng shipper |
| BR-05 | **Lịch sử trạng thái chỉ được thêm.** Mỗi lần đổi trạng thái thêm một dòng ghi đơn, trạng thái, thời điểm, người làm | code chỉ `INSERT`; trigger CSDL `trg_chan_sua_xoa_lich_su` chặn `UPDATE`/`DELETE` (`docs/database/triggers.sql`) |
| BR-06 | Shipper chỉ xem và cập nhật đơn đang gán cho chính mình | so `shipper.nguoi_dung_id` với id trong token, trả 403 |
| BR-07 | Giao thành công hoặc thất bại phải có ảnh. Thất bại phải có lý do trong danh mục chuẩn | `lyDoId` bắt buộc và lưu vào `ly_do_id`; thiếu `anhUrl` trả 400; `anhUrl` phải là link từ kho của hệ thống |
| BR-08 | Không xóa cứng đơn. Hủy và hoàn trả là trạng thái | không có API DELETE |
| BR-09 | COD chỉ tính cho đơn giao thành công, tổng theo shipper và ngày | truy vấn tổng hợp trên `don_giao` và lịch sử |
| BR-10 | Phiếu đối soát có 3 trạng thái: Chờ đối soát, Đã khớp, Có chênh lệch. `chenh_lech = da_nop − tong_cod` | backend tính, app không gửi lên |
| BR-11 | Chỉ gán đơn cho shipper không ở trạng thái Nghỉ | kiểm tra trong giao dịch gán, trả 409 |
| BR-12 | Giao lại thì gỡ shipper cũ, đơn quay về hàng chờ gán | `shipper_id = NULL` khi sang `CHO_GIAO_LAI` |
| BR-13 | Mỗi bước chuyển trạng thái phải nằm trong bảng ở mục 5 | bảng `CHUYEN_TRANG_THAI`, trả 409 kèm các bước hợp lệ |

## 7. Cơ sở dữ liệu

PostgreSQL trên Supabase. Sơ đồ ERD chi tiết và file `schema.sql` do Hưng phụ trách nằm trong `docs/database/`.

```mermaid
erDiagram
    nguoi_dung ||--o| shipper : "là"
    khu_vuc ||--o{ shipper : "phụ trách"
    khu_vuc ||--o{ don_giao : "thuộc phường/xã"
    shipper ||--o{ giay_to_shipper : "có"
    shipper ||--o{ don_giao : "đang cầm"
    don_giao ||--o{ lich_su_trang_thai : "có"
    nguoi_dung ||--o{ lich_su_trang_thai : "cập nhật"
    ly_do_that_bai ||--o{ lich_su_trang_thai : "lý do"
    shipper ||--o{ doi_soat_cod : "đối soát"

    nguoi_dung { int id PK
        string email UK
        string mat_khau_hash
        string ho_ten
        string sdt
        string vai_tro "QUAN_LY / DIEU_PHOI / SHIPPER" }
    khu_vuc { int id PK
        string ten "quận"
        string phuong_xa "không duy nhất: nhiều quận trùng tên phường" }
    shipper { int id PK
        int nguoi_dung_id FK
        string bien_so
        int khu_vuc_phu_trach FK
        string trang_thai "RANH / BAN / NGHI"
        int so_don_toi_da ">0" }
    giay_to_shipper { int id PK
        int shipper_id FK
        string loai "CCCD / GPLX / DANG_KY_XE"
        string so_giay_to
        string anh_url
        date ngay_het_han }
    don_giao { int id PK
        string ma_van_don UK
        string nguoi_nhan
        string sdt_nhan
        string nguoi_gui
        string dia_chi_lay
        string dia_chi
        int khu_vuc_id FK
        decimal trong_luong ">0"
        decimal tien_cod ">=0"
        int shipper_id FK "NULL khi chưa gán"
        string trang_thai
        timestamp han_giao
        string ghi_chu }
    lich_su_trang_thai { int id PK
        int don_id FK
        string trang_thai
        timestamp thoi_diem
        int nguoi_cap_nhat FK
        int ly_do_id FK
        string ghi_chu
        string anh_url }
    ly_do_that_bai { int id PK
        string ma UK
        string mo_ta }
    doi_soat_cod { int id PK
        int shipper_id FK
        date ngay
        decimal tong_cod
        decimal da_nop
        decimal chenh_lech
        string trang_thai }
```

**Ràng buộc chính:**
- `CHECK` cho các cột mã trạng thái (`vai_tro`, `shipper.trang_thai`, `don_giao.trang_thai`), `trong_luong > 0`, `tien_cod >= 0`, `so_don_toi_da > 0`.
- `lich_su_trang_thai`: trigger `BEFORE UPDATE OR DELETE` báo lỗi. Đây là lớp chặn thứ hai, phòng trường hợp code backend có lỗi.
- `doi_soat_cod`: `UNIQUE (shipper_id, ngay)`, mỗi shipper mỗi ngày chỉ có một phiếu.
- `don_giao.khu_vuc_id` tham chiếu `khu_vuc`; backend JOIN bảng này để trả `phuong_xa` và `ten_khu_vuc` cho hai app.
- Trigger thứ hai chặn gán đơn cho shipper đang `NGHI` hoặc đã đủ `so_don_toi_da`, là lớp chặn thứ hai sau giao dịch của backend (BR-04).
- Index trên `don_giao (trang_thai)`, `don_giao (shipper_id)`, `don_giao (khu_vuc_id)`, `lich_su_trang_thai (don_id)` cho bàn điều phối và màn hình theo dõi.

**Dữ liệu mẫu (`seed.sql`):** 2 điều phối và 10 shipper (mật khẩu thử `123456`), 8 khu vực, 5 lý do thất bại, 200 đơn rải đều 7 ngày (26/11 – 02/12/2026) đủ 9 trạng thái, 909 dòng lịch sử, 56 phiếu đối soát (mỗi shipper có phiếu theo ngày), 30 giấy tờ. Vượt mức tối thiểu của đề (10 shipper, 200 đơn, 7 phiếu đối soát).

## 8. Màn hình hai ứng dụng

### App Admin (Android, Java + XML) — Thành

| Màn hình | Use case | API gọi | Tình trạng |
|---|---|---|---|
| `LoginActivity` (lưu token bằng SharedPreferences, tự đăng nhập lại) | UC-01 | `POST /auth/dang-nhap` | Đã có |
| `MainActivity`: bàn điều phối đơn chưa gán, lọc phường/xã + chip trọng lượng | UC-03 | `GET /don-giao?trangThai=CHUA_GAN` | Đã có |
| Dialog chọn shipper: xem đang cầm / tối đa rồi gán | UC-05, UC-06 | `GET /shipper`, `PATCH /don-giao/:id/gan-shipper` | Đã có |
| `TheoDoiDonActivity`: giám sát đủ 9 trạng thái | UC-07 | `GET /don-giao` | Đã có |
| `ChiTietDonActivity`: chi tiết + lịch sử trạng thái, sửa đơn, hủy đơn, xử lý đơn thất bại | UC-02, UC-07, UC-13 | `GET /don-giao/:id`, `PATCH /don-giao/:id/trang-thai` | Đã có |
| `TaoSuaDonActivity`: tạo và sửa đơn | UC-02 | `POST`, `PUT /don-giao`, `GET /danh-muc` | Đã có |
| `QuanLyShipperActivity`, `TaoSuaShipperActivity`: danh sách, thêm/sửa shipper, khóa nhận đơn, giấy tờ | UC-04 | `GET`, `POST`, `PUT /shipper`, `GET /shipper/:id`, `POST /shipper/:id/giay-to` | Đã có |
| `BaoCaoActivity`: đối soát COD (lập phiếu, xác nhận) và báo cáo hiệu suất có biểu đồ | UC-15, UC-16 | `GET`, `POST /doi-soat`, `POST /doi-soat/:id/xac-nhan`, `GET /bao-cao/hieu-suat` | Đã có |

```mermaid
flowchart LR
    A[Đăng nhập] --> B[Bàn điều phối<br/>đơn chưa gán]
    B -->|chọn đơn| C[Dialog chọn shipper<br/>đang cầm / tối đa]
    C -->|gán| B
    B --> D[Theo dõi đơn trong ngày]
    D --> E[Chi tiết + lịch sử]
    E -->|đơn thất bại| F[Giao lại / Hoàn trả]
    B --> G[Quản lý shipper]
    B --> H[Đối soát COD]
    B --> I[Báo cáo]
```

### App Shipper (Flutter) — Kiệt

| Màn hình | Use case | API gọi | Tình trạng |
|---|---|---|---|
| `dang_nhap_screen` (chỉ nhận tài khoản SHIPPER, timeout 60 s vì Render free khởi động chậm) | UC-01 | `POST /auth/dang-nhap` | Đã có |
| `ds_don_screen`: đơn đang cầm, sắp theo hạn giao + công tắc nhận đơn | UC-08, UC-18 | `GET /shipper/toi/don`, `GET /shipper/toi`, `PATCH /shipper/toi/trang-thai` | Đã có |
| `chi_tiet_don_screen`, `ban_do_don_screen`: thông tin đơn, chỉ đường Google Maps, bản đồ OpenStreetMap trong app | UC-09 | dữ liệu từ danh sách | Đã có |
| `ket_qua_giao_screen`: cập nhật trạng thái, chụp ảnh, chọn lý do thất bại | UC-10, UC-11, UC-12, UC-17 | `PATCH /don-giao/:id/trang-thai`, `POST /upload/anh`, `GET /ly-do-that-bai` | Đã có |
| `cod_screen`: COD theo ngày + lịch sử đối soát + tổng còn giữ | UC-14 | `GET /shipper/toi/cod`, `GET /shipper/toi/cod/dang-giu` | Theo ngày đã có; tổng còn giữ: backend sẵn |

```mermaid
flowchart LR
    A[Đăng nhập] --> B[Danh sách đơn<br/>+ công tắc nhận đơn]
    B --> C[Chi tiết đơn]
    C -->|Chỉ đường| M[(Google Maps)]
    C --> O[Bản đồ trong app<br/>OpenStreetMap]
    C -->|Đã lấy hàng → Đang giao| C
    C -->|Thành công| P[Chụp ảnh] --> B
    C -->|Thất bại| L[Chọn lý do + chụp ảnh] --> B
    B --> D[COD của tôi]
```

## 9. API

Định dạng lỗi chung: `{ "loi": "thông báo tiếng Việt", ...chi tiết }`. Chi tiết request/response nằm trong [`backend/api.md`](../backend/api.md). Toàn bộ API dưới đây đã triển khai trên Render từ ngày 15/12/2026, CSDL Supabase đã nạp `schema.sql`, `triggers.sql`, `seed.sql`.

| API | Vai trò | Use case | Tình trạng |
|---|---|---|---|
| `POST /auth/dang-nhap` | Công khai | UC-01 | ✅ Chạy trên Render |
| `GET /don-giao?trangThai=&phuongXa=&khuVucId=&shipper=&tuKg=&denKg=` | Điều phối | UC-03, UC-07 | ✅ Chạy trên Render |
| `PATCH /don-giao/:id/gan-shipper` | Điều phối | UC-06 | ✅ Chạy trên Render |
| `GET /shipper` | Điều phối | UC-05 | ✅ Chạy trên Render |
| `GET /shipper/toi/don` | Shipper | UC-08 | ✅ Chạy trên Render |
| `PATCH /don-giao/:id/trang-thai` (bắt buộc ảnh, hủy từ Đã gán) | Shipper, Điều phối | UC-02, UC-10–13 | ✅ Chạy trên Render |
| `GET /ly-do-that-bai` | Đã đăng nhập | UC-12 | ✅ Chạy trên Render |
| `POST /upload/anh` | Shipper | UC-17 | ✅ Chạy trên Render |
| `GET /shipper/toi`, `PATCH /shipper/toi/trang-thai` | Shipper | UC-18 | ✅ Chạy trên Render |
| `GET /danh-muc` (trạng thái, lý do thất bại, khu vực) | Đã đăng nhập | dùng chung | ✅ Chạy trên Render |
| `GET /don-giao/:id` (kèm lịch sử), `POST`, `PUT /don-giao` | Điều phối | UC-02, UC-07 | ✅ Chạy trên Render |
| `POST`, `PUT /shipper`, `GET /shipper/:id`, `POST /shipper/:id/giay-to` | Điều phối | UC-04 | ✅ Chạy trên Render |
| `GET /shipper/toi/cod`, `GET /shipper/toi/cod/dang-giu`, `GET`, `POST /doi-soat`, `POST /doi-soat/:id/xac-nhan` | Shipper / Quản lý | UC-14, UC-15 | ✅ Chạy trên Render (`/cod/dang-giu` chờ deploy) |
| `GET /bao-cao/hieu-suat?tu=&den=` | Điều phối | UC-16 | ✅ Chạy trên Render |

## 10. Điểm nhấn kỹ thuật

### 10.1. Chặn gán vượt số đơn tối đa (BR-04)

Nếu chỉ "đếm rồi mới gán", hai người điều phối bấm gán cùng lúc cho shipper đang 4/5 đơn có thể cùng đếm ra 4. Cả hai yêu cầu đều qua kiểm tra, shipper thành 6/5.

Backend xử lý bằng cách khóa dòng shipper trước khi đếm:

```sql
BEGIN;
SELECT id, trang_thai, so_don_toi_da FROM shipper WHERE id = $1 FOR UPDATE;  -- yêu cầu thứ hai phải chờ ở đây
SELECT id, trang_thai FROM don_giao WHERE id = $2 FOR UPDATE;
SELECT COUNT(*) FROM don_giao
 WHERE shipper_id = $1 AND trang_thai IN ('DA_GAN','DA_LAY_HANG','DANG_GIAO');
-- đủ đơn: ROLLBACK, trả 409 { dangCam, toiDa }
UPDATE don_giao SET shipper_id = $1, trang_thai = 'DA_GAN' WHERE id = $2;
INSERT INTO lich_su_trang_thai (don_id, trang_thai, nguoi_cap_nhat, ghi_chu) VALUES (...);
COMMIT;
```

Yêu cầu thứ hai chỉ chạy tiếp sau khi yêu cầu thứ nhất COMMIT. Lúc đó nó đếm ra 5 và bị từ chối.

### 10.2. Lịch sử trạng thái append-only (BR-05)

- Mọi thay đổi trạng thái (gán, cập nhật, hủy, giao lại) đều cập nhật `don_giao` **và** thêm một dòng `lich_su_trang_thai` trong cùng một giao dịch. Không bao giờ có chuyện đơn đổi trạng thái mà thiếu dòng lịch sử.
- Code backend không có câu `UPDATE` hay `DELETE` nào trên bảng lịch sử. CSDL có thêm trigger chặn (`docs/database/triggers.sql`), phòng khi có người sửa tay.
- Nhờ vậy truy được ai đổi trạng thái, lúc nào, lý do gì, ảnh nào. Bảng này cũng là nguồn tính thời gian giao trung bình (UC-16).

### 10.3. Các quyết định bảo mật

- Mã shipper luôn lấy từ token, không nhận từ app. Shipper A không thể xem hay sửa đơn của shipper B bằng cách đổi id trong request.
- Ảnh tải qua backend. Khóa Supabase không nằm trong app, và backend chỉ nhận `anhUrl` thuộc kho của hệ thống.
- Mọi câu SQL dùng tham số `$1, $2...`, không nối chuỗi.

## 11. Kiểm thử nghiệm thu (tóm tắt)

| # | Tình huống | Kết quả mong đợi |
|---|---|---|
| 1 | Gọi API không có token hoặc sai vai trò | 401 / 403 |
| 2 | Gán đơn cho shipper đã đủ `so_don_toi_da` bằng Postman | 409, trả số đơn đang cầm và giới hạn |
| 3 | Hai yêu cầu gán cùng lúc | Mỗi đơn chỉ được gán một lần, không vượt giới hạn |
| 4 | Mỗi lần đổi trạng thái | Thêm đúng một dòng lịch sử, dòng cũ giữ nguyên |
| 5 | `UPDATE`/`DELETE` trực tiếp trên `lich_su_trang_thai` | CSDL báo lỗi |
| 6 | Shipper cập nhật đơn của người khác | 403 |
| 7 | Nhảy cóc trạng thái (Đã gán → Thành công) | 409 kèm các bước hợp lệ |
| 8 | Báo thất bại không có lý do | 400 |
| 9 | Ảnh > 5 MB hoặc sai định dạng | 400 |
| 10 | Gán cho shipper đang Nghỉ | 409 |
| 11 | COD đang giữ | Bằng tổng COD các đơn thành công chưa đối soát trong ngày |

Bộ kiểm thử tự động trong repo (`backend/tests/`) có **53 ca** (46 ca Triều viết, 7 ca phân quyền hai vai trò và COD còn giữ), chạy bằng `npm test` trên PostgreSQL nhúng (PGlite) nạp đúng `schema.sql` và `triggers.sql`, bao phủ các tình huống 1–10 ở trên kể cả hai yêu cầu gán đồng thời. Danh sách ca theo luồng nằm trong [`docs/TEST_CASE_THEO_FLOW.md`](TEST_CASE_THEO_FLOW.md).
