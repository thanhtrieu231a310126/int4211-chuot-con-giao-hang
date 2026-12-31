# App Shipper — Nhóm Chuột Con

Ứng dụng Flutter của Kiệt, dùng chung backend với app điều phối.

## Backend và tài khoản thử

- API dùng chung: `https://chuot-con-backend.onrender.com` (cấu hình tại `lib/config/api_config.dart`).
- Shipper thử trong seed của nhóm: `shipper1@chuotcon.vn` hoặc `shipper2@chuotcon.vn`, mật khẩu mẫu `123456`.
- Tài khoản điều phối trong seed: `dieuphoi@chuotcon.vn`, mật khẩu mẫu `123456`; dùng app Admin, không đăng nhập app Shipper.

Đây là tài khoản dữ liệu mẫu trong `docs/database/seed.sql` trên nhánh main. Nếu nhóm đã đổi tài khoản trên backend, lấy thông tin hiện tại từ người điều phối; không thử đăng nhập liên tục khi máy chủ báo giới hạn. Render có thể cần thời gian khởi động ở lần gọi đầu.

Từ thư mục gốc repository, chạy `cd client-flutter` trước các lệnh bên dưới. Các thư mục backend/admin đầy đủ nằm ở main hoặc PR tương ứng; nhánh Client không chứa toàn bộ mã hai thành phần đó.

## Kiểm tra trước khi bàn giao

- Unit/widget test dùng HTTP giả lập không chứng minh dữ liệu được lưu ở backend thật.
- Kiểm tra thêm trên Android thật: đăng nhập, mất mạng, xoay màn hình lúc nhập, camera/cấp quyền và mở bản đồ ngoài.
- Kiểm tra hai app cùng dữ liệu với tài khoản/đơn kiểm thử được nhóm cho phép. Không tự đổi đơn hoặc chốt phiếu thật chỉ để chụp ảnh demo.
- Khi được yêu cầu xuất bản nộp, dùng `flutter build apk --release` từ đúng commit đã chốt; tệp ở `build/app/outputs/flutter-apk/app-release.apk`. Cài bản release đó lên điện thoại thật, không thay bằng APK debug.
- Tổng COD còn giữ toàn kỳ lấy từ API /shipper/toi/cod/dang-giu; không tự cộng từ danh sách phiếu lịch sử bị giới hạn.

## Chạy Android

```powershell
flutter pub get
flutter devices
flutter run -d emulator-5554 --no-pub
```

Đổi mã thiết bị theo kết quả `flutter devices`. Backend mặc định nằm trong `lib/config/api_config.dart`.

Dự án hiện ưu tiên mobile. Cấu hình riêng trong pubspec tắt đích Windows/Linux để `pub get` không bị dừng vì symlink trên máy Windows chưa bật Developer Mode. Không đổi cấu hình Flutter toàn máy. Sau khi thêm plugin, phải chạy `flutter pub get` thành công để tạo đủ đăng ký plugin Android; chỉ biên dịch thành công chưa chứng minh plugin đã được đăng ký.

## Kiểm tra

```powershell
flutter test --no-pub
flutter analyze --no-pub
flutter test integration_test/giao_hang_android_test.dart -d emulator-5554 --no-pub
```

Lệnh cuối là bài kiểm thử trên Android có hỗ trợ thao tác camera: khi log hiện `E2E_CAMERA_READY`, bấm chụp và chấp nhận ảnh trên máy ảo, tổng cộng hai lần. Camera/plugin Android chạy thật; HTTP được giả lập trong bài test để không đổi đơn và trạng thái shipper trên Render. Bài này kiểm tra đăng nhập, công tắc nhận đơn, hai bước tiến trình, giao thành công, lỗi tải ảnh và thử lại, giao thất bại kèm lý do/ghi chú, tải lại danh sách và đăng xuất.

`ApiService.taoClientKiemThu` chỉ được đặt trong bài test và xóa ở finally. App thông thường vẫn dùng HTTP client thật; không có dữ liệu đơn giả trong luồng sản phẩm.

Kiểm thử Android với HTTP giả lập không thay cho kiểm thử tải ảnh và lưu kết quả trên backend thật. iOS chưa được kiểm thử trên thiết bị.

## Bản đồ giao hàng vector

Chi tiết đơn → Xem bản đồ giao hàng dùng MapLibre Native (`maplibre_gl 0.28.1`) và vector OpenFreeMap/OpenMapTiles từ dữ liệu OpenStreetMap. Không dùng Google Maps SDK/key/billing. Nút Chỉ đường bằng Google Maps vẫn mở ứng dụng ngoài theo địa chỉ đơn.

Style được lưu trong `assets/maps/vietnam-style.json`, dựa trên [OpenFreeMap Liberty](https://openfreemap.org/quick_start/). Không dùng tile raster OSM chứa chữ. Nền Natural Earth mức thấp trong style gốc chỉ là ảnh địa hình không nhãn. Ghi nguồn OpenFreeMap / OpenMapTiles / OpenStreetMap được giữ trong bản đồ và dưới khung. Dịch vụ công cộng không có bảo đảm hoạt động liên tục; không tải hàng loạt.

### Chính sách nhãn và cờ

- Tên ngoài hai vùng biển kiểm tra ưu tiên `name:vi`, sau đó tên Latin/Anh/gốc. Tên đường và điểm giao TP.HCM được giữ.
- Hai khung lọc (kinh độ/vĩ độ: 110.5–113.5/15–18 và 111–118/6–12.5) chỉ dùng chọn nhãn, **không phải ranh lãnh thổ hoặc ranh biển**. Không vẽ hai khung đó ra bản đồ.
- Trong khung, các lớp chữ nền chỉ giữ tên biển tiếng Việt; không vẽ tên hành chính nguồn như Tây Sa, Nam Sa, Tam Sa hoặc tên đường/POI chưa đối chiếu. Không gán tên một quận/huyện thành tên một đảo.
- Hai lớp riêng hiển thị Quần đảo Hoàng Sa (Việt Nam), Quần đảo Trường Sa (Việt Nam) ở zoom<9.5. Từ zoom9.5 dùng tên đảo tiếng Việt có sẵn trong dữ liệu, thêm cờ đỏ sao vàng. Cờ được tạo bằng Canvas, không phụ thuộc emoji.
- Chỉ gắn cờ khi `class=island`, có `name:vi`, thuộc khung lọc và tên nằm trong danh sách cho phép trong style. Không gắn cờ tùy tiện cho mọi đảo có tên tiếng Việt trong một khung biển. Hai alias Đảo Đá Lớn B/C được hiển thị là Đá Lớn B/C.
- Đây là sửa lớp hiển thị chữ/icon, không tô màu che ảnh, không sửa hình đảo/đường bờ/ranh của nguồn. Không gọi sản phẩm là bản đồ ranh giới đã được thẩm định. Chưa xác nhận đủ mọi đảo/đá/bãi; địa danh chưa có tên Việt hoặc chưa nằm trong danh sách cho phép không tự được đoán tên/gắn cờ.

### Điều khiển và kiểm tra

Điểm đỏ là điểm giao gợi ý từ geocoding thiết bị; không xác minh đúng số nhà. Điểm xanh là vị trí mới lấy khi bấm Vị trí của tôi. Về điểm giao trở lại zoom16. Cấu hình style lỗi/chờ quá30giây có thông báo và nút tải lại; đây không phải xác minh mọi tile mạng đã tải thành công.

```powershell
flutter test --no-pub
flutter analyze --no-pub
flutter test integration_test/ban_do_vector_android_test.dart -d emulator-5554 --no-pub
```

Bài cuối dùng MapLibre/plugin/network tile thật, địa chỉ đối chiếu giả lập; không đăng nhập hoặc sửa đơn backend. Kiểm tra các lớp được render tại Phú Lâm/Trường Sa và tên đường TP.HCM; không thay kiểm kê địa danh toàn quốc. iOS chưa được kiểm thử trên thiết bị.

## Vị trí của tôi và đối chiếu điểm giao
- Chỉ khi bấm Vị trí của tôi, app xin quyền khi sử dụng và lấy một vị trí mới (timeout20giây). Chấm xanh và sai số hiển thị trên màn; không theo dõi nền hoặc gửi tọa độ shipper lên backend. Bấm Về điểm giao đưa camera về điểm đỏ, zoom16.
- Thiết bị tắtGPS/từ chối quyền/khóa quyền/lấy vị trí thất bại đều báo hướng dẫn, vẫn xem được điểm giao. Máy ảo có thể trả tọa độ mô phỏng, không phải vị trí thật của người dùng.
- Câu tìm địa chỉ đã loại phần bị lặp (vd phường), vẫn giữ nguyên địa chỉ backend. App tra ngược tọa độ để hiện địa chỉ tìm được cho người dùng đối chiếu. Đây chưa phải xác minh đúng số nhà; nếu không khớp cần hỏi người nhận/điều phối. Không tự ghi tọa độ vào đơn hoặc dùng GPS shipper thay điểm giao.
- Android khai báo coarse/fine, iOS có NSLocationWhenInUseUsageDescription; chưa kiểm thử iOS. Google Maps ngoài vẫn nhận địa chỉ đơn và tự xử lý quyền riêng.

Nút Tìm địa chỉ trên Google Maps mở bước xác nhận trước khi gửi câu tìm. Không dùng tọa độ geocoder thiết bị làm đích chỉ đường và không tự bắt đầu dẫn đường.

## Phiên đăng nhập
Token được lưu bằng shared_preferences, không lưu mật khẩu. Khi mở app, máy chủ xác nhận phiên và vai trò trước khi vào danh sách. Hết hạn/sai quyền thì xóa phiên; lỗi mạng cho thử lại và giữ phiên. Đăng xuất xóa cả RAM và bộ nhớ.

Kiểm tra plugin Android với HTTP giả lập: `flutter test integration_test/luu_phien_android_test.dart -d emulator-5554 --no-pub`. Không đổi đơn hoặc đăng nhập Render.


## Dịch vụ lưu bản nháp giao hàng
Dịch vụ `BanNhapService` lưu ảnh bằng chứng, ghi chú, lý do và cờ kết quả chưa xác định trong thư mục application support của ứng dụng. Dữ liệu tách theo tài khoản, mã đơn và loại kết quả; tên thư mục không chứa token gốc. Không lưu mật khẩu hoặc URL ảnh đã upload. Đây là dữ liệu cục bộ, không phải xác nhận giao hàng đã được máy chủ tiếp nhận.

Ghi được xếp hàng; giữ tối đa hai thế hệ cho từng đơn/loại kết quả để thử đọc bản trước khi bản mới bị gián đoạn. Bản quá 7 ngày không được khôi phục, tệp cũ được dọn khi lưu tiếp. Tổng tệp nháp còn hạn được giới hạn 50 MB cho mỗi tài khoản; nếu không lưu được, dịch vụ trả lỗi để màn hình xử lý. Android tắt sao lưu ứng dụng. Chức năng này không cung cấp mã hóa dữ liệu nháp riêng.

Dịch vụ đã được tích hợp vào form kết quả: hỏi phục hồi khi mở lại, cảnh báo khi rời màn hình và yêu cầu đối chiếu trạng thái trước khi gửi bản nháp cũ. Tự lưu được trì hoãn 400 ms và khi tạm dừng ứng dụng; không bảo đảm dữ liệu chưa kịp lưu nếu tiến trình bị đóng đột ngột.

Kiểm thử dịch vụ: `flutter test test/ban_nhap_test.dart --no-pub`. Kiểm tra plugin Android thật với dữ liệu riêng: `flutter test integration_test/ban_nhap_android_test.dart -d emulator-5554 --no-pub`. Bài native không đăng nhập, không gọi backend và xóa dữ liệu kiểm thử khi kết thúc.

## COD còn giữ toàn kỳ
Màn COD gọi `GET /shipper/toi/cod/dang-giu` bằng Bearer token của shipper đang đăng nhập. Thẻ tổng dùng trực tiếp `tongDangGiu`; danh sách từng ngày dùng `theoNgay[].con_giu`. App không tự cộng từ 14 phiếu lịch sử, không lấy tiền ngày đang chọn làm tổng tồn và không trừ tiền tại client. Backend quyết định các trường hợp chưa có phiếu, chờ đối soát, nộp đủ/thiếu/dư.

Bộ chọn ngày chỉ áp dụng cho chi tiết ngày qua `GET /shipper/toi/cod?ngay=YYYY-MM-DD`: tổng đã thu, đơn giao thành công, phiếu và lịch sử. Tổng còn giữ toàn kỳ không bị lọc theo ngày đang xem. Tải lại sẽ đọc lại cả hai API; nếu một API lỗi hoặc dữ liệu sai thì báo thử lại, không hiển thị số 0 hoặc số của ngày thay cho tổng còn giữ. Hai request là hai lần đọc độc lập, không phải snapshot giao dịch nguyên tử.

Kiểm thử HTTP giả lập: `flutter test test/cod_test.dart test/cod_builder_test.dart test/cod_dang_giu_test.dart --no-pub`. Chưa xác nhận số dư thực tế trên backend triển khai trong lượt sửa này.

## Xác nhận địa chỉ trước khi chỉ đường
Nút Tìm địa chỉ trên Google Maps hiện địa chỉ đơn gốc và câu tìm kiếm có thể sửa. Mặc định giữ đầy đủ khu vực trong câu tìm kiếm để tránh trùng đường. Người dùng có thể chủ động chọn tìm rút gọn theo số nhà/tên đường tại TP.HCM và phải đối chiếu kết quả. Android dùng geo URI chỉ định ứng dụng Google Maps; nếu không mở được ứng dụng thì dùng Google Maps trên web; nền tảng khác dùng Maps Search trên web. Google quyết định kết quả nên không bảo đảm mọi địa chỉ đều mở được thẻ duy nhất. Người dùng kiểm tra số nhà/tên đường, chọn đúng kết quả rồi bấm Chỉ đường trong Maps. Không tự chuyển địa chỉ thành tọa độ và không tự coi địa điểm Maps đoán là đích chính xác. Kiểm tra trên máy ảo: liên kết directions cũ gửi35NguyễnDu nhưng Maps chọnMUJI35-45LêThánhTôn; nguyên nhân nội bộ bộ tìm kiếm Google chưa xác định. Search cũng không bảo đảm đúng số nhà nếu dữ liệu thiếu.

## Package Android của nhóm
Application ID và namespace Android: `vn.edu.vhu.ltdd.chuotcon.client`. Activity khởi động: `vn.edu.vhu.ltdd.chuotcon.client/.MainActivity`. Giữ tên hiển thị Chuột Con Giao Hàng và kênh mở Google Maps hiện có; tên Dart package vẫn là `app_client`.

Do đổi Application ID từ bản cũ, Android cài thành ứng dụng riêng. Phiên đăng nhập và nháp của package cũ không tự chuyển sang package mới; cần đăng nhập lại. Không gỡ ứng dụng cũ tự động hoặc xóa dữ liệu của nó.
