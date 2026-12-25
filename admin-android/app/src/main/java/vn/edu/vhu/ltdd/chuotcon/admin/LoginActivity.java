package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.view.View;
import android.widget.Toast;
import android.util.Log;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import org.json.JSONObject;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


/**
 * LoginActivity: Màn hình Đăng nhập gọi API thật lên máy chủ Render.
 */
public class LoginActivity extends AppCompatActivity {
    private static final String TAG = "ChuotCon_Admin";
    private TextInputLayout tilUsername, tilPassword;
    private TextInputEditText etUsername, etPassword;
    private MaterialButton btnLogin;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_login);

        // Auto vào thẳng Bàn điều phối nếu đã có Token lưu sẵn
        SharedPreferences prefLogin = getSharedPreferences("ChuotConPref", MODE_PRIVATE);
        String savedToken = prefLogin.getString("TOKEN", null);
        String savedVaiTro = prefLogin.getString("VAI_TRO", null);
        if (savedToken != null && !savedToken.isEmpty() && savedVaiTro != null && !savedVaiTro.isEmpty()) {
            startActivity(new Intent(this, MainActivity.class));
            finish();
            return;
        }

        // Bảo đảm nội dung cuộn an toàn trước thanh trạng thái, thanh điều hướng và bàn phím
        View scrollLogin = findViewById(R.id.scrollLogin);
        final int padL = scrollLogin.getPaddingLeft();
        final int padT = scrollLogin.getPaddingTop();
        final int padR = scrollLogin.getPaddingRight();
        final int padB = scrollLogin.getPaddingBottom();
        ViewCompat.setOnApplyWindowInsetsListener(scrollLogin, (v, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.ime());
            v.setPadding(padL + bars.left, padT + bars.top, padR + bars.right, padB + bars.bottom);
            return insets;
        });
        ViewCompat.requestApplyInsets(scrollLogin);

        tilUsername = findViewById(R.id.tilUsername);
        tilPassword = findViewById(R.id.tilPassword);
        etUsername = findViewById(R.id.etUsername);
        etPassword = findViewById(R.id.etPassword);
        btnLogin = findViewById(R.id.btnLogin);
        btnLogin.setOnClickListener(v -> xuLyDangNhap());
        findViewById(R.id.tvQuenMatKhau).setOnClickListener(v -> hienThiHopThoaiQuenMatKhau());

        // Nhập mật khẩu xong bấm Enter -> Tự Đăng Nhập
        etPassword.setOnEditorActionListener((v, actionId, event) -> {
            if (actionId == android.view.inputmethod.EditorInfo.IME_ACTION_DONE ||
                    (event != null && event.getKeyCode() == android.view.KeyEvent.KEYCODE_ENTER && event.getAction() == android.view.KeyEvent.ACTION_DOWN)) {
                xuLyDangNhap();
                return true;
            }
            return false;
        });
    }

    private void xuLyDangNhap() {
        String email = etUsername.getText() != null ? etUsername.getText().toString().trim() : "";
        String matKhau = etPassword.getText() != null ? etPassword.getText().toString().trim() : "";

        tilUsername.setError(null);
        tilPassword.setError(null);

        // 1. Kiểm tra để trống
        if (email.isEmpty()) {
            tilUsername.setError("Vui lòng nhập Email");
            etUsername.requestFocus();
            return;
        }

        if (matKhau.isEmpty()) {
            tilPassword.setError("Vui lòng nhập mật khẩu");
            etPassword.requestFocus();
            return;
        }

        // Khóa nút và đổi chữ sang trạng thái Loading chống bấm liên tục
        btnLogin.setEnabled(false);
        btnLogin.setText("Đang đăng nhập...");

        // 3. GỌI API THẬT LÊN RENDER
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        ApiService.DangNhapRequest request = new ApiService.DangNhapRequest(email, matKhau);

        apiService.dangNhap(request).enqueue(new Callback<ApiService.DangNhapResponse>() {
            @Override
            public void onResponse(Call<ApiService.DangNhapResponse> call, Response<ApiService.DangNhapResponse> response) {
                btnLogin.setEnabled(true);
                btnLogin.setText("ĐĂNG NHẬP");

                if (response.isSuccessful() && response.body() != null && response.body().nguoiDung != null) {
                    ApiService.DangNhapResponse data = response.body();

                    // Kiểm tra phân quyền: cho DIEU_PHOI hoặc QUAN_LY vào app Admin
                    String vaiTro = data.nguoiDung.vaiTro;
                    if ("DIEU_PHOI".equals(vaiTro) || "QUAN_LY".equals(vaiTro)) {
                        Toast.makeText(LoginActivity.this, "Đăng nhập thành công: " + data.nguoiDung.hoTen, Toast.LENGTH_SHORT).show();

                        // Lưu Token, Tên và Vai trò vào bộ nhớ máy
                        getSharedPreferences("ChuotConPref", MODE_PRIVATE)
                                .edit()
                                .putString("TOKEN", data.token)
                                .putString("HO_TEN", data.nguoiDung.hoTen)
                                .putString("VAI_TRO", vaiTro)
                                .apply();

                        // Chuyển sang màn hình chính
                        Intent intent = new Intent(LoginActivity.this, MainActivity.class);
                        startActivity(intent);
                        finish();
                    } else if ("SHIPPER".equals(vaiTro)) {
                        // Tài khoản Shipper -> Chặn quyền
                        Toast.makeText(LoginActivity.this, "Tài khoản của bạn là Shipper! Vui lòng dùng App Shipper.", Toast.LENGTH_LONG).show();
                    } else {
                        Toast.makeText(LoginActivity.this, "Tài khoản không có quyền truy cập App Admin!", Toast.LENGTH_LONG).show();
                    }
                } else {
                    int code = response.code();
                    String loiServer = docThongBaoLoi(response);
                    Log.w(TAG, "Đăng nhập thất bại HTTP " + code + ": " + loiServer);

                    if (code == 400 || code == 401) {

                        // Lỗi nhập thiếu hoặc sai email/mật khẩu
                        String thongBao = (loiServer != null) ? loiServer : "Email hoặc mật khẩu không chính xác";
                        tilPassword.setError(thongBao);
                        Toast.makeText(LoginActivity.this, thongBao, Toast.LENGTH_SHORT).show();
                    } else if (code >= 500) {
                        // Lỗi phía máy chủ Render / Supabase (không báo nhầm sai mật khẩu)
                        String thongBao = "Máy chủ / Cơ sở dữ liệu (Supabase) đang tạm ngưng hoặc gặp sự cố (Mã: " + code + ").";
                        if (loiServer != null) {
                            thongBao += "\nChi tiết: " + loiServer;
                        }
                        thongBao += "\n\nNhắc bạn giữ Supabase mở lại dự án (Restore/Resume) nếu bị tạm dừng, rồi bấm Thử lại.";
                        new AlertDialog.Builder(LoginActivity.this)
                                .setTitle("Lỗi máy chủ (" + code + ")")
                                .setMessage(thongBao)
                                .setPositiveButton("Thử lại", (d, w) -> xuLyDangNhap())
                                .setNegativeButton("Đóng", null)
                                .show();
                    } else {
                        String thongBao = (loiServer != null) ? loiServer : "Đăng nhập thất bại (Mã: " + code + ")";
                        Toast.makeText(LoginActivity.this, thongBao, Toast.LENGTH_LONG).show();
                    }
                }
            }

            @Override
            public void onFailure(Call<ApiService.DangNhapResponse> call, Throwable t) {
                btnLogin.setEnabled(true);
                btnLogin.setText("ĐĂNG NHẬP");
                Log.e(TAG, "Lỗi kết nối khi đăng nhập", t);
                new AlertDialog.Builder(LoginActivity.this)
                        .setTitle("Không kết nối được máy chủ")
                        .setMessage("Vui lòng kiểm tra kết nối mạng hoặc đợi máy chủ Render khởi động lại rồi bấm Thử lại.")
                        .setPositiveButton("Thử lại", (d, w) -> xuLyDangNhap())
                        .setNegativeButton("Đóng", null)
                        .show();
            }
        });
    }

    // Đọc trường "loi" trong JSON lỗi trả về từ backend
    private String docThongBaoLoi(Response<?> response) {
        try {
            if (response.errorBody() != null) {
                String raw = response.errorBody().string();
                JSONObject json = new JSONObject(raw);
                if (json.has("loi")) {
                    return json.getString("loi");
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Không đọc được errorBody", e);
        }
        return null;
    }

    private void hienThiHopThoaiQuenMatKhau() {
        String emailDaNhap = etUsername.getText() != null ? etUsername.getText().toString().trim() : "";
        String noiDung = emailDaNhap.isEmpty()
                ? "Tài khoản Điều phối / Quản lý được cấp nội bộ trên hệ thống.\n\nVui lòng liên hệ Quản lý hoặc Quản trị viên để được cấp lại mật khẩu mới."
                : "Tài khoản Điều phối / Quản lý được cấp nội bộ trên hệ thống.\n\nVui lòng liên hệ Quản lý hoặc Quản trị viên để cấp lại mật khẩu cho email:\n" + emailDaNhap;

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Quên mật khẩu?")
                .setMessage(noiDung)
                .setPositiveButton("Đã hiểu", null)
                .create();

        dialog.setOnShowListener(d -> {
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(
                        ContextCompat.getDrawable(this, R.drawable.bg_dialog_surface));
            }
            if (dialog.getButton(AlertDialog.BUTTON_POSITIVE) != null) {
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setTextColor(
                        ContextCompat.getColor(this, R.color.brand_primary));
            }
        });
        dialog.show();
    }
}