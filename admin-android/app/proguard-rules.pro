# Giữ nguyên tên biến JSON cho Retrofit & Gson khi bật R8 (tránh dữ liệu bị null)
-keepattributes Signature
-keepattributes *Annotation*
-keep class vn.edu.vhu.ltdd.appadmin.ApiService** { *; }
-keep class vn.edu.vhu.ltdd.appadmin.DonHang { *; }

# Giữ các class vẽ biểu đồ MPAndroidChart
-keep class com.github.mikephil.charting.** { *; }

# Bỏ qua cảnh báo thư viện mạng không ảnh hưởng khi chạy Android
-dontwarn retrofit2.**
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn javax.annotation.**