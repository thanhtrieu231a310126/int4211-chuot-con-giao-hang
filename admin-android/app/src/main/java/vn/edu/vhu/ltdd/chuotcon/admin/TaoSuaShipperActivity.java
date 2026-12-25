package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.util.Patterns;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.content.ContextCompat;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class TaoSuaShipperActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private EditText edtEmail, edtMatKhau, edtHoTen, edtSdt, edtBienSo, edtSoDonToiDa;
    private Spinner spKhuVuc, spTrangThai;
    private MaterialButton btnLuuShipper;

    private final List<ApiService.KhuVucApi> danhSachKhuVuc = new ArrayList<>();
    private ArrayAdapter<ApiService.KhuVucApi> adapterKhuVuc;
    private final List<String> maTrangThai = Arrays.asList("RANH", "BAN", "NGHI");
    private final List<String> tenTrangThai = Arrays.asList("Rảnh (nhận đơn)", "Bận", "Nghỉ (khóa nhận đơn mới)");

    private String token;
    private int shipperId = -1; // <= 0: Thêm mới | > 0: Sửa
    private int khuVucBanDau = -1;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_tao_sua_shipper);

        EdgeToEdgeUtil.apDungTopInset(findViewById(R.id.headerTaoSuaShipper));
        EdgeToEdgeUtil.apDungBottomInset(findViewById(R.id.scrollTaoSuaShipper));

        android.content.SharedPreferences pref = getSharedPreferences("ChuotConPref", MODE_PRIVATE);
        token = pref.getString("TOKEN", null);
        String vaiTro = pref.getString("VAI_TRO", null);
        if (token == null || token.isEmpty() || !"QUAN_LY".equals(vaiTro)) {
            if (token != null && !token.isEmpty()) {
                Toast.makeText(this, "Chỉ Quản lý mới được thêm hoặc sửa Shipper!", Toast.LENGTH_SHORT).show();
            }
            finish();
            return;
        }

        MaterialCardView cardTaiKhoan = findViewById(R.id.cardTaiKhoanShipper);
        LinearLayout layoutTrangThai = findViewById(R.id.layoutTrangThaiShipperSua);
        TextView tvTieuDe = findViewById(R.id.tvTieuDeTaoShipper);
        TextView tvMoTa = findViewById(R.id.tvMoTaTaoShipper);

        edtEmail = findViewById(R.id.edtEmailShipper);
        edtMatKhau = findViewById(R.id.edtMatKhauShipper);
        edtHoTen = findViewById(R.id.edtHoTenShipper);
        edtSdt = findViewById(R.id.edtSdtShipper);
        edtBienSo = findViewById(R.id.edtBienSoShipper);
        edtSoDonToiDa = findViewById(R.id.edtSoDonToiDa);
        spKhuVuc = findViewById(R.id.spKhuVucShipper);
        spTrangThai = findViewById(R.id.spTrangThaiShipper);
        btnLuuShipper = findViewById(R.id.btnLuuShipper);

        findViewById(R.id.btnQuayLaiTaoShipper).setOnClickListener(v -> finish());

        cauHinhSpinner();

        Intent intent = getIntent();
        shipperId = intent.getIntExtra("SHIPPER_ID", -1);
        if (shipperId > 0) {
            tvTieuDe.setText("Sửa Shipper #" + shipperId);
            tvMoTa.setText("Đổi thông tin, giới hạn đơn hoặc khóa nhận đơn (Nghỉ)");
            btnLuuShipper.setText("Lưu thay đổi");
            cardTaiKhoan.setVisibility(View.GONE);
            layoutTrangThai.setVisibility(View.VISIBLE);

            edtHoTen.setText(intent.getStringExtra("HO_TEN"));
            edtSdt.setText(intent.getStringExtra("SDT"));
            edtBienSo.setText(intent.getStringExtra("BIEN_SO"));
            edtSoDonToiDa.setText(String.valueOf(intent.getIntExtra("SO_DON_TOI_DA", 5)));
            khuVucBanDau = intent.getIntExtra("KHU_VUC_ID", -1);

            String tt = intent.getStringExtra("TRANG_THAI");
            int idx = maTrangThai.indexOf(tt);
            if (idx >= 0) spTrangThai.setSelection(idx);
        }

        btnLuuShipper.setOnClickListener(v -> luuShipper());
        taiKhuVuc();
    }

    private void cauHinhSpinner() {
        adapterKhuVuc = new ArrayAdapter<ApiService.KhuVucApi>(
                this, android.R.layout.simple_spinner_item, danhSachKhuVuc) {
            @NonNull
            @Override
            public View getView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.text_primary));
                tv.setTextSize(14f);
                return tv;
            }

            @Override
            public View getDropDownView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getDropDownView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.text_primary));
                tv.setBackgroundColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.bg_surface));
                tv.setPadding(24, 24, 24, 24);
                return tv;
            }
        };
        adapterKhuVuc.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spKhuVuc.setAdapter(adapterKhuVuc);

        ArrayAdapter<String> adapterTt = new ArrayAdapter<String>(
                this, android.R.layout.simple_spinner_item, tenTrangThai) {
            @NonNull
            @Override
            public View getView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.text_primary));
                tv.setTextSize(14f);
                return tv;
            }

            @Override
            public View getDropDownView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getDropDownView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.text_primary));
                tv.setBackgroundColor(ContextCompat.getColor(TaoSuaShipperActivity.this, R.color.bg_surface));
                tv.setPadding(24, 24, 24, 24);
                return tv;
            }
        };
        adapterTt.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spTrangThai.setAdapter(adapterTt);
    }

    private void taiKhuVuc() {
        ApiService api = ApiClient.getClient().create(ApiService.class);
        api.layDanhMuc("Bearer " + token).enqueue(new Callback<ApiService.DanhMucResponse>() {
            @Override
            public void onResponse(Call<ApiService.DanhMucResponse> call, Response<ApiService.DanhMucResponse> response) {
                if (response.isSuccessful() && response.body() != null && response.body().khuVuc != null) {
                    danhSachKhuVuc.clear();
                    danhSachKhuVuc.addAll(response.body().khuVuc);
                    adapterKhuVuc.notifyDataSetChanged();

                    if (khuVucBanDau > 0) {
                        for (int i = 0; i < danhSachKhuVuc.size(); i++) {
                            if (danhSachKhuVuc.get(i).id == khuVucBanDau) {
                                spKhuVuc.setSelection(i);
                                break;
                            }
                        }
                    }
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                }
            }

            @Override
            public void onFailure(Call<ApiService.DanhMucResponse> call, Throwable t) {
                Toast.makeText(TaoSuaShipperActivity.this, "Không tải được khu vực", Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void luuShipper() {
        String hoTen = layChuoi(edtHoTen);
        String sdt = layChuoi(edtSdt);
        String bienSo = layChuoi(edtBienSo);
        String strToiDa = layChuoi(edtSoDonToiDa);

        if (shipperId <= 0) {
            String email = layChuoi(edtEmail);
            String matKhau = layChuoi(edtMatKhau);
            if (!Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
                edtEmail.setError("Email không hợp lệ");
                edtEmail.requestFocus();
                return;
            }
            if (matKhau.length() < 6 || matKhau.length() > 72) {
                edtMatKhau.setError("Mật khẩu từ 6 đến 72 ký tự");
                edtMatKhau.requestFocus();
                return;
            }
        }

        if (hoTen.isEmpty()) {
            edtHoTen.setError("Vui lòng nhập họ tên");
            edtHoTen.requestFocus();
            return;
        }
        if (!sdt.matches("^0\\d{9,10}$")) {
            edtSdt.setError("SĐT gồm 10–11 số, bắt đầu bằng 0");
            edtSdt.requestFocus();
            return;
        }
        if (bienSo.isEmpty()) {
            edtBienSo.setError("Vui lòng nhập biển số xe");
            edtBienSo.requestFocus();
            return;
        }
        if (danhSachKhuVuc.isEmpty() || spKhuVuc.getSelectedItem() == null) {
            Toast.makeText(this, "Đang tải khu vực, vui lòng chờ!", Toast.LENGTH_SHORT).show();
            return;
        }

        int soDonToiDa = 5;
        if (!strToiDa.isEmpty()) {
            try {
                soDonToiDa = Integer.parseInt(strToiDa);
                if (soDonToiDa < 1 || soDonToiDa > 50) {
                    edtSoDonToiDa.setError("Số đơn tối đa từ 1 đến 50");
                    edtSoDonToiDa.requestFocus();
                    return;
                }
            } catch (Exception e) {
                edtSoDonToiDa.setError("Số đơn tối đa phải là số nguyên");
                edtSoDonToiDa.requestFocus();
                return;
            }
        }

        ApiService.KhuVucApi kv = (ApiService.KhuVucApi) spKhuVuc.getSelectedItem();
        ApiService api = ApiClient.getClient().create(ApiService.class);
        btnLuuShipper.setEnabled(false);

        if (shipperId <= 0) {
            btnLuuShipper.setText("Đang tạo...");
            ApiService.ThemShipperRequest body = new ApiService.ThemShipperRequest();
            body.email = layChuoi(edtEmail);
            body.matKhau = layChuoi(edtMatKhau);
            body.hoTen = hoTen;
            body.sdt = sdt;
            body.bienSo = bienSo;
            body.khuVucPhuTrach = kv.id;
            body.soDonToiDa = soDonToiDa;

            api.themShipper("Bearer " + token, body).enqueue(taoCallback("Thêm Shipper"));
        } else {
            btnLuuShipper.setText("Đang lưu...");
            ApiService.SuaShipperRequest body = new ApiService.SuaShipperRequest();
            body.hoTen = hoTen;
            body.sdt = sdt;
            body.bienSo = bienSo;
            body.khuVucPhuTrach = kv.id;
            body.soDonToiDa = soDonToiDa;
            body.trangThai = maTrangThai.get(spTrangThai.getSelectedItemPosition());

            api.suaShipper("Bearer " + token, shipperId, body).enqueue(taoCallback("Lưu thay đổi"));
        }
    }

    private Callback<ApiService.ShipperApi> taoCallback(String tenNut) {
        return new Callback<ApiService.ShipperApi>() {
            @Override
            public void onResponse(Call<ApiService.ShipperApi> call, Response<ApiService.ShipperApi> response) {
                btnLuuShipper.setEnabled(true);
                btnLuuShipper.setText(tenNut);
                if (response.isSuccessful() && response.body() != null) {
                    Toast.makeText(TaoSuaShipperActivity.this,
                            (shipperId <= 0 ? "Đã thêm shipper: " : "Đã cập nhật: ") + response.body().ho_ten,
                            Toast.LENGTH_LONG).show();
                    AppDataCache.danhDauShipperThayDoi();
                    finish();
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    xuLyLoiBackend(response);
                }
            }

            @Override
            public void onFailure(Call<ApiService.ShipperApi> call, Throwable t) {
                btnLuuShipper.setEnabled(true);
                btnLuuShipper.setText(tenNut);
                Log.e(TAG, "Lỗi lưu shipper", t);
                Toast.makeText(TaoSuaShipperActivity.this, "Mất kết nối mạng!", Toast.LENGTH_SHORT).show();
            }
        };
    }

    private void xuLyLoiBackend(Response<?> response) {
        String loi = "Thao tác thất bại (Mã: " + response.code() + ")";
        String truong = null;
        try {
            if (response.errorBody() != null) {
                JSONObject json = new JSONObject(response.errorBody().string());
                if (json.has("loi")) loi = json.getString("loi");
                if (json.has("truong")) truong = json.getString("truong");
            }
        } catch (Exception ignored) {}

        if ("email".equals(truong)) { edtEmail.setError(loi); edtEmail.requestFocus(); }
        else if ("matKhau".equals(truong)) { edtMatKhau.setError(loi); edtMatKhau.requestFocus(); }
        else if ("hoTen".equals(truong)) { edtHoTen.setError(loi); edtHoTen.requestFocus(); }
        else if ("sdt".equals(truong)) { edtSdt.setError(loi); edtSdt.requestFocus(); }
        else if ("bienSo".equals(truong)) { edtBienSo.setError(loi); edtBienSo.requestFocus(); }
        else if ("soDonToiDa".equals(truong)) { edtSoDonToiDa.setError(loi); edtSoDonToiDa.requestFocus(); }

        Toast.makeText(this, loi, Toast.LENGTH_LONG).show();
    }

    private String layChuoi(EditText edt) {
        return edt.getText() != null ? edt.getText().toString().trim() : "";
    }

    private void xuLyHetPhien() {
        getSharedPreferences("ChuotConPref", MODE_PRIVATE).edit().clear().apply();
        Intent i = new Intent(this, LoginActivity.class);
        i.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(i);
        finish();
    }
}