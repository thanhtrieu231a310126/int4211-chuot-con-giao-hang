# Test case theo luồng giao hàng

Mốc đối chiếu: `main` tại `29774e7`. Nguồn: [đặc tả nghiệp vụ](PHAN_TICH_NGHIEP_VU.md), [hợp đồng API](../backend/api.md), [mã nguồn backend](../backend/src). Bộ ca kiểm thử thủ công qua Postman hoặc HTTP client trên môi trường test. Các bảng mô tả kết quả mong đợi. Kết quả chạy thực tế nằm ở mục cuối.

## Theo dõi phạm vi chức năng

| Use case | Mức triển khai trên main | Ca kiểm thử |
|---|---|---|
| UC-01 • Đăng nhập | Backend cấp JWT và kiểm tra vai trò | AUTH-01–05 |
| UC-02 • Tạo, sửa và hủy đơn | Có hủy đơn chưa gán. Tạo và sửa đơn chưa có route | ORD-05–06 |
| UC-03, UC-07 • Lọc và theo dõi đơn | Có danh sách, lọc trạng thái, phường/xã và shipper. Bộ lọc trọng lượng và ngày chưa có | ORD-01–04 |
| UC-04 • Quản lý tài khoản shipper | Có danh sách và hồ sơ cá nhân. Tạo/sửa tài khoản, quản lý giấy tờ chưa có | SHP-01–02 |
| UC-05–06 • Xem tải và gán đơn | Có đếm đơn đang cầm, gán lần đầu và gán lại | SHP-01, ASN-01–07, E2E-01–02 |
| UC-08–09 • Đơn của tôi, chi tiết và bản đồ | Có danh sách kèm dữ liệu đơn. Route chi tiết/lịch sử và giao diện chỉ đường chưa có trên main | SHP-02–03 |
| UC-10–13 • Tiến trình, thành công, thất bại và xử lý thất bại | Có các bước chuyển trạng thái. Phần tổng hợp COD thuộc UC-14–15 | STS-01–11, E2E-01–03 |
| UC-14–16 • COD và báo cáo | Chưa có route tổng hợp COD, đối soát và báo cáo | Chờ triển khai |
| UC-17 • Ảnh bằng chứng | Có upload và lưu URL vào lịch sử. Ảnh hiện là trường tùy chọn khi cập nhật đơn | IMG-01–06, STS-08 |
| UC-18 • Bật/tắt nhận đơn | Có xem và cập nhật trạng thái nhận đơn | SHP-02, SHP-04–05 |
| Hỗ trợ tích hợp | Có health check, danh mục và xử lý lỗi chung | API-01–04 |

## Chuẩn bị và ghi nhận kết quả

1. Chạy backend bằng Node.js 20 trở lên trên môi trường test. Trong thư mục `backend`, cài bằng `npm ci`, tạo `.env` từ `.env.example`, cấu hình PostgreSQL test và chạy `npm start`. Dùng `BASE_URL=http://localhost:3000` hoặc URL test mà nhóm cấp. Chuẩn bị Supabase test và bucket `anh-bang-chung` cho các ca upload. Repo tại mốc đối chiếu chưa có schema/seed chạy được, nên lấy schema và dữ liệu test từ nhóm trước khi chạy.
2. Chuẩn bị một tài khoản điều phối **DP**, hai tài khoản shipper **S1/S2** có hồ sơ và một tài khoản shipper **S0** chưa có hồ sơ cho ca riêng. Có thể dùng tài khoản thử nghiệm trong tài liệu API nếu đã seed trên môi trường test. Lưu token theo tài khoản. Với request nghiệp vụ, thêm `Authorization: Bearer <token>`. Dùng JSON cho body, riêng upload dùng multipart.
3. Chuẩn bị S1 giới hạn 2, S2 giới hạn 5, mặc định `RANH`. Tạo các đơn giả lập với mã vận đơn riêng theo lần chạy, lấy ID thực từ danh sách hoặc fixture. Mỗi ca ghi rõ trạng thái xuất phát. Dùng đơn độc lập hoặc khôi phục fixture giữa các ca có ghi dữ liệu. Với E2E-01–03, bắt đầu mỗi luồng với S1/S2 còn chỗ.
4. Danh mục cần ít nhất một lý do hợp lệ **L1** và hai phường/xã **P1/P2**. Dùng P1 có dấu và khoảng trắng, ví dụ `Phường Bến Thành`, nếu có trong DB test. Chuẩn bị đơn cùng hạn giao, hạn khác nhau và hạn null nếu schema cho phép. Chuẩn bị ảnh JPG/PNG/WebP mẫu không chứa dữ liệu cá nhân và một ảnh lớn hơn 5 MiB.
5. Với ca cập nhật đơn, lưu trạng thái, shipper và lịch sử trước bước ghi. Sau mỗi lần gán hoặc chuyển hợp lệ, kiểm tra thêm đúng một dòng lịch sử, đúng đơn, trạng thái, thời điểm và ID người thực hiện, các dòng cũ giữ nguyên. Với request bị từ chối, trạng thái, shipper và lịch sử giữ nguyên. Nếu có quyền đọc DB test, dùng truy vấn dưới đây với tham số bind là ID đơn. Nếu thiếu quyền, đánh dấu phần lịch sử **Blocked** và ghi riêng kết quả HTTP.
6. Ghi vào biên bản mỗi lần chạy: ID ca, commit/môi trường, dữ liệu thực tế, HTTP status và response đã bỏ token, kết quả DB, Pass/Fail/Blocked, lỗi tái hiện nếu có. Chạy theo thứ tự API/AUTH → danh mục, danh sách, hồ sơ → E2E → ca dữ liệu sai và đồng thời.

```sql
SELECT id, trang_thai, shipper_id FROM don_giao WHERE id = $1;

SELECT id, don_id, trang_thai, thoi_diem, nguoi_cap_nhat, ghi_chu, anh_url
FROM lich_su_trang_thai WHERE don_id = $1 ORDER BY id;
```

## Luồng nghiệm thu xuyên vai trò

### E2E-01 • Điều phối gán đơn, S1 giao thành công

| Bước | Thao tác | Mong đợi |
|---|---|---|
| 1 | DP và S1 đăng nhập bằng `POST /auth/dang-nhap`. DP gọi `GET /don-giao?trangThai=CHUA_GAN` rồi `GET /shipper` | 200. Đơn A có `shipper_id=null`. S1 còn ít nhất một suất |
| 2 | DP gọi `PATCH /don-giao/{A}/gan-shipper` với `{"shipperId":<S1.id>}` | 200, A sang `DA_GAN`. Tải S1 tăng đúng 1. Lịch sử ghi người điều phối và ghi chú gán |
| 3 | S1 và S2 lần lượt gọi `GET /shipper/toi/don` | A xuất hiện với S1. Danh sách S2 không chứa A |
| 4 | S1 gọi `PATCH /don-giao/{A}/trang-thai` hai lần với `{"trangThai":"DA_LAY_HANG"}`, sau đó `{"trangThai":"DANG_GIAO"}` | Mỗi lần 200 và thêm một dòng lịch sử. A vẫn nằm trong danh sách đang cầm. Tải S1 giữ nguyên qua hai bước |
| 5 | S1 gửi JPG qua `POST /upload/anh`, trường `anh`. Dùng URL trả về khi PATCH trạng thái với `{"trangThai":"THANH_CONG","anhUrl":"<URL>"}` | Upload 200, URL mở được. PATCH 200, A là `THANH_CONG`. Dòng lịch sử thành công lưu đúng URL |
| 6 | S1 tải lại đơn của mình và hồ sơ. DP lọc `GET /don-giao?trangThai=THANH_CONG&shipper=<S1.id>` | A rời danh sách đang cầm. Tải S1 giảm 1 so với bước 4. DP vẫn thấy A với shipper S1 và giá trị `tien_cod` ban đầu |

### E2E-02 • Giao thất bại, đưa về chờ giao lại, gán S2

| Bước | Thao tác | Mong đợi |
|---|---|---|
| 1 | Với đơn B chưa gán, thực hiện E2E-01 bước 1–4 cho S1 | B ở `DANG_GIAO` và thuộc S1 |
| 2 | S1 gọi `GET /ly-do-that-bai`, lấy ID L1. Upload ảnh rồi PATCH `{"trangThai":"THAT_BAI","lyDoId":<L1.id>,"ghiChu":"Gọi 3 lần","anhUrl":"<URL>"}` | 200, B là `THAT_BAI` và rời danh sách đang cầm. Tải S1 giảm 1. Lịch sử có `[<L1.ma>] <L1.mo_ta> - Gọi 3 lần` và đúng URL |
| 3 | DP lọc `THAT_BAI`, rồi PATCH B với `{"trangThai":"CHO_GIAO_LAI"}` | 200, B có `shipper_id=null`. DP tìm được B khi lọc `CHO_GIAO_LAI` |
| 4 | DP gán B cho S2. S1 và S2 tải lại danh sách đang cầm | 200, B quay về `DA_GAN` với S2 và chỉ xuất hiện trong danh sách S2. Lịch sử lần giao đầu vẫn còn |
| 5 | S1 thử cập nhật B sang `DA_LAY_HANG`. Sau đó S2 thực hiện cùng bước | S1 nhận 403. S2 nhận 200, lịch sử bước lấy hàng ghi ID người dùng S2 |
| 6 | S2 cập nhật `DANG_GIAO`, upload ảnh mới rồi chốt `THANH_CONG` | 200 từng bước. B rời danh sách S2. Lịch sử giữ được cả ảnh thất bại lần đầu và ảnh thành công lần sau |

### E2E-03 • Giao thất bại và hoàn trả

| Bước | Thao tác | Mong đợi |
|---|---|---|
| 1 | Với đơn C, thực hiện E2E-02 bước 1–2 | C ở `THAT_BAI`, có lịch sử lý do và ảnh |
| 2 | DP PATCH C với `{"trangThai":"DA_HOAN_TRA"}`, sau đó lọc `GET /don-giao?trangThai=DA_HOAN_TRA` | 200. C xuất hiện ở danh sách hoàn trả, vẫn giữ shipper S1 theo code. Tải S1 không tăng trở lại |
| 3 | DP thử gán C cho S2 rồi thử chuyển C sang `CHO_GIAO_LAI` | Cả hai nhận 409, C vẫn `DA_HOAN_TRA`, lịch sử không tăng |

## Ca chức năng và xử lý lỗi

### API và đăng nhập

| ID | Dữ liệu và bước thực hiện | Mong đợi |
|---|---|---|
| API-01 | Gọi `GET /` và `GET /health` không token khi DB hoạt động | Cả hai 200. Gốc có `ten` và `trangThai=ok`. Health có `csdl=ok` và thời gian ISO |
| API-02 | Trên instance test riêng, cấu hình kết nối DB không khả dụng rồi gọi `GET /health` | 200, `trangThai=ok`, `csdl=loi` |
| API-03 | Gọi GET đường dẫn chưa đăng ký. Sau đó gửi JSON lỗi cú pháp với Content-Type JSON tới đăng nhập | Lần lượt 404 `Không tìm thấy đường dẫn` và 400 `Dữ liệu JSON không hợp lệ` |
| API-04 | Dùng DP và S1 gọi cả `GET /danh-muc` và `GET /ly-do-that-bai`. So sánh lý do với DB test | 200 cho cả hai vai trò. Danh mục có 9 mã trạng thái đơn, 3 mã trạng thái shipper, khu vực và lý do. Lý do ở hai endpoint giống nhau và xếp theo ID |
| AUTH-01 | POST `/auth/dang-nhap` với email và mật khẩu hợp lệ của DP, S1, S2 | 200, token và `nguoiDung{id,hoTen,vaiTro}` đúng người. Token dùng được trên API đúng vai trò. Claim hết hạn sau 7 ngày kể từ lúc cấp |
| AUTH-02 | Đăng nhập với email đúng/mật khẩu sai và email chưa tồn tại/mật khẩu bất kỳ | Cả hai 401, cùng thông báo `Email hoặc mật khẩu không đúng` |
| AUTH-03 | Lần lượt bỏ email, bỏ mật khẩu, gửi một trường rỗng | Mỗi lần 400, `Thiếu email hoặc mật khẩu` |
| AUTH-04 | Gọi `GET /danh-muc` với header vắng, token hỏng, JWT test đã hết hạn | 401. Thiếu header trả `Thiếu token`, hai trường hợp còn lại trả `Token không hợp lệ hoặc đã hết hạn` |
| AUTH-05 | S1 gọi GET `/don-giao`, GET `/shipper` và PATCH gán. DP gọi GET `/shipper/toi`, GET `/shipper/toi/don`, PATCH công tắc và POST upload | Tất cả 403, `Không có quyền thực hiện`. Dữ liệu đơn và hồ sơ giữ nguyên |

### Điều phối xem đơn và shipper xem hồ sơ

| ID | Dữ liệu và bước thực hiện | Mong đợi |
|---|---|---|
| ORD-01 | DP gọi `GET /don-giao` với fixture có đơn đã gán/chưa gán, ba hạn giao và trường hợp đồng hạn | 200, sắp hạn sớm trước, đồng hạn theo ID tăng, hạn null đứng cuối nếu có. Đơn đã gán hiện `ten_shipper`, đơn chưa gán có `ten_shipper=null`. Kiểm kiểu chuỗi của `trong_luong` và `tien_cod` với cột PostgreSQL NUMERIC |
| ORD-02 | Chuẩn bị đơn khác nhau về trạng thái, P1/P2 và S1/S2. DP gọi riêng từng bộ lọc `trangThai`, `phuongXa`, `shipper`; sau đó ghép cả ba. URL-encode P1 | 200. Mỗi lần chỉ có đơn thỏa toàn bộ điều kiện đã gửi. Đối chiếu đúng tập ID, kể cả đơn gần giống nhưng lệch một điều kiện |
| ORD-03 | DP lọc kết hợp theo một tổ hợp không có đơn | 200 và `[]` |
| ORD-04 | Trên fixture biệt lập có 501 đơn cùng thỏa bộ lọc, DP gọi danh sách | 200, đúng 500 đơn đầu theo hạn giao rồi ID |
| ORD-05 | DP PATCH đơn `CHUA_GAN` với `{"trangThai":"DA_HUY"}`, rồi lọc `DA_HUY` | 200, đơn còn trong hệ thống với trạng thái `DA_HUY`, shipper null và có một dòng lịch sử hủy |
| ORD-06 | DP thử hủy đơn `DA_GAN` qua PATCH trạng thái | 409, `tu=DA_GAN`, `den=DA_HUY`, `duocPhep=[]` |
| SHP-01 | Với S1 có một đơn ở mỗi trạng thái `DA_GAN`, `DA_LAY_HANG`, `DANG_GIAO` và thêm đơn đã kết thúc, DP gọi `GET /shipper`. Dùng fixture riêng có giới hạn phù hợp | 200, tải S1 đúng 3. Kiểm tra giới hạn, trạng thái và khu vực khớp hồ sơ. Danh sách xếp theo ID |
| SHP-02 | S1 gọi `GET /shipper/toi`. Lặp lại với fixture `RANH`, `BAN`, `NGHI` | 200, đúng hồ sơ và tải của S1. `nhan_don=true` với RANH/BAN, false với NGHI |
| SHP-03 | S1 gọi `GET /shipper/toi/don` và thử truyền `?shipper=<S2.id>`. Lặp khi S1 không còn đơn đang cầm | 200, cả hai request chỉ thấy `DA_GAN`, `DA_LAY_HANG`, `DANG_GIAO` của S1, theo hạn rồi ID. Khi hết đơn trả `[]` |
| SHP-04 | S1 có đơn X `DA_GAN` và còn một suất. PATCH `/shipper/toi/trang-thai` với boolean false, GET lại hồ sơ. DP thử gán Y. S1 cập nhật X sang `DA_LAY_HANG`, bật lại bằng true, DP thử gán lại Y | Tắt trả 200 với NGHI/false và giữ tải. DP nhận 409 khi gán Y. X vẫn cập nhật 200. Bật trả RANH/true và gán Y thành công |
| SHP-05 | S1 gửi `{"nhanDon":"false"}` rồi `{}`. Dùng S0 gọi GET hồ sơ và PATCH với boolean true | Dữ liệu sai trả 400 `nhanDon phải là true hoặc false`. S0 nhận 404 `Tài khoản chưa có hồ sơ shipper` ở cả hai request |

### Gán đơn và giới hạn tải

Các ca ASN dùng `PATCH /don-giao/{id}/gan-shipper` với token DP và body `{"shipperId":<id>}`.

| ID | Dữ liệu và bước thực hiện | Mong đợi |
|---|---|---|
| ASN-01 | S1 đang cầm đúng 1 trên giới hạn 2 và ở RANH. Gán đơn mới X, sau đó gán đơn mới Y | X trả 200, tải lên 2. Y trả 409, `dangCam=2`, `toiDa=2`, Y giữ `CHUA_GAN` và shipper null |
| ASN-02 | Thử ID đơn `abc`, `shipperId=1.5` và body thiếu shipperId, từng request riêng | Mỗi lần 400, `Mã đơn hoặc mã shipper không hợp lệ` |
| ASN-03 | Gán đơn tồn tại cho ID shipper không tồn tại. Sau đó gán ID đơn không tồn tại cho S1 đang RANH | Mỗi lần 404, tương ứng `Không tìm thấy shipper` hoặc `Không tìm thấy đơn` |
| ASN-04 | S1 ở NGHI và còn chỗ. Gán đơn `CHUA_GAN` cho S1 | 409, `Shipper đang nghỉ, không thể nhận đơn` |
| ASN-05 | DP dùng S2 còn chỗ để gán lại đơn đang `DA_GAN` cho S1. Lặp với đơn `THAT_BAI` chưa được đưa về chờ giao lại | 409 `Đơn không ở trạng thái chờ gán`, trường `trangThai` đúng trạng thái hiện tại |
| ASN-06 | S1 còn đúng một suất, hai đơn X/Y `CHUA_GAN`. Gửi hai request gán song song từ hai client và chờ cả hai. Lặp trên fixture mới | Đúng một 200 và một 409 đủ tải. Tải bằng giới hạn, chỉ đơn thắng có thêm lịch sử gán |
| ASN-07 | X `CHUA_GAN`, S1/S2 đều còn chỗ. Gửi đồng thời hai request gán cùng X cho S1 và S2 | Đúng một 200 và một 409 đơn không còn chờ gán. X có một shipper, lịch sử thêm đúng một dòng, tổng tải hai shipper tăng 1 |

### Chuyển trạng thái và lịch sử

Các ca STS gửi JSON tới `PATCH /don-giao/{id}/trang-thai`. Bước thành công đầy đủ đã có ở E2E-01–03.

| ID | Dữ liệu và bước thực hiện | Mong đợi |
|---|---|---|
| STS-01 | S1 có đơn `DA_GAN`, gửi `{"trangThai":"THANH_CONG"}` | 409, `tu=DA_GAN`, `den=THANH_CONG`, `duocPhep=["DA_LAY_HANG"]` |
| STS-02 | S2 gửi `DA_LAY_HANG` cho đơn `DA_GAN` của S1. DP thử cùng bước trên đơn đó | S2 nhận 403 `Đơn này không được gán cho bạn`. DP nhận 409 và `duocPhep=[]` |
| STS-03 | S1 đang giao. Gửi `THAT_BAI` lần lượt với lý do thiếu, `"1"` dạng chuỗi và ID số nguyên không tồn tại | 400 từng lần. Hai trường hợp đầu yêu cầu chọn lý do, trường hợp cuối báo lý do không tồn tại |
| STS-04 | S1 có đơn `DANG_GIAO`. Gửi `THAT_BAI` với L1, bỏ ghi chú và ảnh | 200 theo hành vi hiện tại. Lịch sử có mã, mô tả lý do và `anh_url=null`. Đơn rời danh sách đang cầm |
| STS-05 | Dùng đơn đang `DANG_GIAO` của S1. Gửi ghi chú 501 ký tự ASCII rồi ghi chú kiểu số, sau đó gửi ghi chú đúng 500 ký tự để chốt `THANH_CONG` | Hai request đầu 400 ghi chú không hợp lệ. Request cuối 200, lưu đủ 500 ký tự |
| STS-06 | S1 gửi ID đơn `abc` với trạng thái hợp lệ, gửi trạng thái hợp lệ tới ID số nguyên không tồn tại, gửi body thiếu hoặc trạng thái kiểu số tới đơn có thật | Lần lượt 400 mã đơn, 404 không tìm thấy đơn, 400 thiếu trạng thái mới |
| STS-07 | S1 gửi một mã trạng thái lạ cho đơn của mình ở `DA_LAY_HANG`, sau đó thử quay về `DA_GAN` | Mỗi lần 409. `duocPhep=["DANG_GIAO"]` |
| STS-08 | S1 chốt đơn đang giao bằng `{"trangThai":"THANH_CONG"}`, bỏ ảnh và ghi chú | 200 theo hành vi hiện tại. Trạng thái thành công, `anh_url=null` trong lịch sử |
| STS-09 | Với đơn của S1 ở `DANG_GIAO`, gửi `THANH_CONG` hai lần liên tiếp | Lần đầu 200. Lần hai 409 từ `THANH_CONG`, `duocPhep=[]`. Chỉ thêm một dòng thành công |
| STS-10 | Hai client dùng cùng token S1 gửi đồng thời yêu cầu `DA_LAY_HANG` cho một đơn `DA_GAN` | Một 200 và một 409. Kết quả cuối `DA_LAY_HANG`, chỉ thêm một dòng lịch sử |
| STS-11 | S1 gửi `THANH_CONG` cho đơn đang giao với `anhUrl` là số, là đường dẫn tương đối, rồi là URL HTTPS ngoài bucket khi có cấu hình Supabase | Hai request đầu 400 đường dẫn ảnh không hợp lệ. URL ngoài bucket trả 400 yêu cầu upload qua API |

### Ảnh bằng chứng

| ID | Dữ liệu và bước thực hiện | Mong đợi |
|---|---|---|
| IMG-01 | S1 gọi `POST /upload/anh` ba lần, từng file JPG, PNG, WebP hợp lệ dưới 5 MiB, đúng MIME, trường `anh`. GET URL trả về | Upload 200, URL thuộc bucket cấu hình, phần mở rộng tương ứng. URL mở được và ảnh đọc được |
| IMG-02 | S1 gửi file JPEG trên 5 MiB | 400, `Ảnh vượt quá 5 MB` |
| IMG-03 | S1 gửi multipart không file, GIF đúng MIME, JPEG ở field `file`, rồi hai JPEG cùng field `anh` | Tất cả 400. Hai ca đầu báo thiếu ảnh/sai định dạng. Hai ca sau báo dữ liệu ảnh không hợp lệ |
| IMG-04 | Trên instance test thiếu cấu hình Storage, S1 gửi JPEG hợp lệ | 503, `Máy chủ chưa cấu hình lưu trữ ảnh` |
| IMG-05 | Trên test hoặc dịch vụ mô phỏng, cấu hình đủ biến nhưng Storage trả HTTP lỗi khi upload JPEG hợp lệ | 502, `Không tải được ảnh lên kho lưu trữ` |
| IMG-06 | S1 gửi hai ảnh hợp lệ trùng tên file gốc trong hai request, rồi lấy cả hai URL | Cả hai 200, URL khác nhau, cả hai ảnh vẫn truy cập được |

## Điểm cần chốt khi nghiệm thu

- BR-07 yêu cầu ảnh khi giao thành công hoặc thất bại. STS-04 và STS-08 kỳ vọng HTTP 200 theo code hiện tại. Nếu dùng BR-07 làm tiêu chí nghiệm thu, ghi **Fail nghiệp vụ** khi hai bước này được chấp nhận. Backend hiện kiểm tiền tố URL bucket khi có cấu hình Supabase và lọc MIME khai báo khi upload. Việc xác minh URL trỏ đến đối tượng có thật và kiểm nội dung file chưa được mã nguồn thể hiện.
- API ghi lịch sử bằng INSERT. Phần trigger khóa sửa/xóa cần kiểm riêng trên schema đã triển khai. Route lấy lịch sử chưa có, nên bộ test dùng truy vấn chỉ đọc để kiểm.
- Tài liệu mô hình có cột `ly_do_id` trong lịch sử. Route hiện lưu mã và mô tả lý do vào `ghi_chu`. E2E-02 kiểm theo dữ liệu mà route thực sự ghi.
- Repo tại mốc này chưa có mã nguồn hai app để chạy UI. Sau khi app vào phạm vi, chạy lại E2E-01–03 từ màn hình thật và đối chiếu dữ liệu/API, bổ sung ca Maps, nút theo trạng thái và điều hướng khi token hết hạn.
- Khi có commit mới, cập nhật mốc đối chiếu và dòng UC liên quan, bổ sung ca cho route hoặc bước chuyển mới, rồi chạy lại luồng E2E bị ảnh hưởng cùng các ca phân quyền và giới hạn tải liên quan.

## Kết quả chạy ngày 2026-11-30

Đã gửi request HTTP đến backend thật từ commit `29774e7` trên Node.js 24.22.3. Backend kết nối PostgreSQL nhúng (PGlite) qua giao thức PostgreSQL, dùng schema tối thiểu và dữ liệu giả lập. Các ca upload dùng máy chủ HTTP mô phỏng Storage và đối chiếu nội dung tải về với dữ liệu đã gửi. Các ca song song gửi hai request đồng thời từ client trong môi trường nhúng.

| Nhóm | ID đã chạy | Kết quả theo hành vi API hiện tại |
|---|---|---:|
| API và danh mục | API-01–04 | 4/4 Pass |
| Đăng nhập và phân quyền | AUTH-01–05 | 5/5 Pass |
| Danh sách và hủy đơn | ORD-01–06 | 6/6 Pass |
| Hồ sơ, tải và nhận đơn | SHP-01–05 | 5/5 Pass |
| Gán đơn | ASN-01–07 | 7/7 Pass |
| Chuyển trạng thái và lịch sử | STS-01–11 | 11/11 Pass |
| Ảnh bằng chứng | IMG-01–06 | 6/6 Pass |
| Luồng xuyên vai trò | E2E-01–03 | 3/3 Pass |
| **Tổng** | | **47/47 Pass** |

**Nghiệm thu BR-07** • STS-04 và STS-08 đều **Fail nghiệp vụ**. Request chốt giao thất bại (có lý do) hoặc chốt giao thành công khi thiếu ảnh đều nhận HTTP 200. Dòng lịch sử lưu `anh_url=null`.

Chưa xác minh trên schema triển khai, Supabase Storage thật hoặc hai ứng dụng di động. Kết quả các ca đồng thời phản ánh hành vi trên PostgreSQL nhúng. Cần chạy lại các ca đó trên PostgreSQL triển khai để xác nhận hành vi khóa giữa các kết nối độc lập.
