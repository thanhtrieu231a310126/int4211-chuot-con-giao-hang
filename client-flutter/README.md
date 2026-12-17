# App Shipper — Nhóm Chuột Con

Ứng dụng Flutter của Kiệt, dùng chung backend với app điều phối.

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

## Bản đồ giao hàng OpenStreetMap

Chi tiết đơn → Xem bản đồ giao hàng hiển thị OpenStreetMap bằng flutter_map8.4, có điểm giao gợi ý và nút phóng to/thu nhỏ. Không cần Google Maps SDK, API key hoặc file maps-config. Chạy flutter run bình thường.

Địa chỉ chữ từ backend được geocoding của thiết bị tìm tọa độ, thêm ngữ cảnh TP.HCM/Việt Nam theo phạm vi dự án. Điểm tìm được cần người dùng kiểm tra. Không yêu cầu quyền vị trí hoặc tự cập nhật đơn.

Nút Chỉ đường bằng Google Maps giữ nguyên: mở Maps ngoài bằng URL HTTPS, chỉ gửi địa chỉ, không gửi token/tên/SĐT/COD. Bản đồ nhúng là OpenStreetMap, không phải Google Maps.

Tile HTTPS từ tile.openstreetmap.org, nhận diện com.chuotcon.app_client, cache native tối đa100MB theo HTTP headers qua built-in cache; panBuffer0, không tải hàng loạt/offline. Ghi nguồn © OpenStreetMap contributors hiển thị trên bản đồ và mở trang copyright khi chạm. Nền lỗi có nút tải lại; không tự lặp tải. Dịch vụ công cộng không có SLA, cần đánh giá nhà cung cấp riêng khi mở rộng.

File maps-config.android.json cũ được giữ riêng và ignore, app không đọc nữa. Không tự xóa key hoặc tài khoản Google Cloud của người dùng. iOS chưa build/test trên Windows.

Test: flutter test --no-pub test/ban_do_test.dart. Tọa độ/tile/launch trong widget test được giả lập; cần kiểm tra nền thật trên Android riêng.

Tài liệu: https://docs.fleaflet.dev/tile-servers/using-openstreetmap-direct và https://operations.osmfoundation.org/policies/tiles/.

## Vị trí của tôi và đối chiếu điểm giao
- Chỉ khi bấm Vị trí của tôi, app xin quyền khi sử dụng và lấy một vị trí mới (timeout20giây). Chấm xanh và sai số hiển thị trên màn; không theo dõi nền hoặc gửi tọa độ shipper lên backend. Bấm Về điểm giao đưa camera về điểm đỏ, zoom16.
- Thiết bị tắtGPS/từ chối quyền/khóa quyền/lấy vị trí thất bại đều báo hướng dẫn, vẫn xem được điểm giao. Máy ảo có thể trả tọa độ mô phỏng, không phải vị trí thật của người dùng.
- Câu tìm địa chỉ đã loại phần bị lặp (vd phường), vẫn giữ nguyên địa chỉ backend. App tra ngược tọa độ để hiện địa chỉ tìm được cho người dùng đối chiếu. Đây chưa phải xác minh đúng số nhà; nếu không khớp cần hỏi người nhận/điều phối. Không tự ghi tọa độ vào đơn hoặc dùng GPS shipper thay điểm giao.
- Android khai báo coarse/fine, iOS có NSLocationWhenInUseUsageDescription; chưa kiểm thử iOS. Google Maps ngoài vẫn nhận địa chỉ đơn và tự xử lý quyền riêng.
