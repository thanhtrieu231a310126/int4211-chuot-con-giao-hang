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
