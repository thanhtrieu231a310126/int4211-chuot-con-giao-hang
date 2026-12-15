package vn.edu.vhu.ltdd.appadmin;

import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.View;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.chip.ChipGroup;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class QuanLyShipperActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private TextView tvThongKeShipper, tvTrongShipper, tvThongBaoLoiShipper;
    private EditText edtTimShipper;
    private ChipGroup chipGroupTrangThaiShipper;
    private ProgressBar progressBarShipper;
    private LinearLayout layoutLoiShipper;
    private RecyclerView rvShipper;

    private final List<ApiService.ShipperApi> tatCaShipper = new ArrayList<>();
    private final List<ApiService.ShipperApi> danhSachHienThi = new ArrayList<>();
    private ShipperAdapter adapter;

    private String token;
    private String trangThaiDangChon = "TAT_CA";
    private String tuKhoaTimKiem = "";

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_quan_ly_shipper);

        // Ánh xạ view
        tvThongKeShipper = findViewById(R.id.tvThongKeShipper);
        tvTrongShipper = findViewById(R.id.tvTrongShipper);
        tvThongBaoLoiShipper = findViewById(R.id.tvThongBaoLoiShipper);
        edtTimShipper = findViewById(R.id.edtTimShipper);
        chipGroupTrangThaiShipper = findViewById(R.id.chipGroupTrangThaiShipper);
        progressBarShipper = findViewById(R.id.progressBarShipper);
        layoutLoiShipper = findViewById(R.id.layoutLoiShipper);
        rvShipper = findViewById(R.id.rvShipper);

        findViewById(R.id.btnQuayLaiShipper).setOnClickListener(v -> finish());
        findViewById(R.id.btnLamMoiShipper).setOnClickListener(v -> taiDanhSachShipper());
        findViewById(R.id.btnThuLaiShipper).setOnClickListener(v -> taiDanhSachShipper());

        // Lấy token đã lưu khi đăng nhập
        token = getSharedPreferences("ChuotConPref", MODE_PRIVATE).getString("TOKEN", null);
        if (token == null || token.isEmpty()) {
            Toast.makeText(this, "Vui lòng đăng nhập lại!", Toast.LENGTH_SHORT).show();
            finish();
            return;
        }

        // Cấu hình RecyclerView
        rvShipper.setLayoutManager(new LinearLayoutManager(this));
        adapter = new ShipperAdapter(danhSachHienThi, this::hienThiChiTietShipper);
        rvShipper.setAdapter(adapter);

        // Lọc theo chip trạng thái
        chipGroupTrangThaiShipper.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (checkedIds.isEmpty()) return;
            int id = checkedIds.get(0);
            if (id == R.id.chipShipperRanh) {
                trangThaiDangChon = "RANH";
            } else if (id == R.id.chipShipperBan) {
                trangThaiDangChon = "BAN";
            } else if (id == R.id.chipShipperNghi) {
                trangThaiDangChon = "NGHI";
            } else {
                trangThaiDangChon = "TAT_CA";
            }
            locDanhSachShipper();
        });

        // Tìm kiếm theo tên, SĐT hoặc biển số
        edtTimShipper.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {}

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                tuKhoaTimKiem = s != null ? s.toString().trim().toLowerCase(Locale.ROOT) : "";
                locDanhSachShipper();
            }

            @Override
            public void afterTextChanged(Editable s) {}
        });

        taiDanhSachShipper();
    }

    private void taiDanhSachShipper() {
        progressBarShipper.setVisibility(View.VISIBLE);
        layoutLoiShipper.setVisibility(View.GONE);
        tvTrongShipper.setVisibility(View.GONE);
        rvShipper.setVisibility(View.GONE);
        tvThongKeShipper.setText("Đang tải danh sách từ Render...");

        Log.d(TAG, "Gọi GET /shipper từ QuanLyShipperActivity");
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachShipper("Bearer " + token).enqueue(new Callback<List<ApiService.ShipperApi>>() {
            @Override
            public void onResponse(Call<List<ApiService.ShipperApi>> call, Response<List<ApiService.ShipperApi>> response) {
                progressBarShipper.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    tatCaShipper.clear();
                    tatCaShipper.addAll(response.body());
                    capNhatThongKeHeader();
                    locDanhSachShipper();
                    Log.d(TAG, "Tải thành công " + tatCaShipper.size() + " shipper");
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    hienThiLoiMang("Máy chủ trả về lỗi (Mã: " + response.code() + "). Vui lòng thử lại.");
                }
            }

            @Override
            public void onFailure(Call<List<ApiService.ShipperApi>> call, Throwable t) {
                progressBarShipper.setVisibility(View.GONE);
                Log.e(TAG, "Lỗi kết nối khi tải shipper", t);
                hienThiLoiMang("Mất kết nối hoặc máy chủ Render đang khởi động.\nVui lòng kiểm tra mạng rồi bấm Thử lại.");
            }
        });
    }

    private void capNhatThongKeHeader() {
        int ranh = 0;
        int ban = 0;
        int nghi = 0;
        for (ApiService.ShipperApi s : tatCaShipper) {
            if ("NGHI".equals(s.trang_thai)) {
                nghi++;
            } else if ("BAN".equals(s.trang_thai)) {
                ban++;
            } else {
                ranh++;
            }
        }
        tvThongKeShipper.setText("Tổng: " + tatCaShipper.size()
                + "  •  Rảnh: " + ranh
                + "  •  Bận: " + ban
                + "  •  Nghỉ: " + nghi);
    }

    private void locDanhSachShipper() {
        danhSachHienThi.clear();
        for (ApiService.ShipperApi s : tatCaShipper) {
            boolean khopTrangThai = "TAT_CA".equals(trangThaiDangChon)
                    || trangThaiDangChon.equals(s.trang_thai);

            boolean khopTuKhoa = true;
            if (!tuKhoaTimKiem.isEmpty()) {
                String ten = s.ho_ten != null ? s.ho_ten.toLowerCase(Locale.ROOT) : "";
                String sdt = s.sdt != null ? s.sdt.toLowerCase(Locale.ROOT) : "";
                String bienSo = s.bien_so != null ? s.bien_so.toLowerCase(Locale.ROOT) : "";
                khopTuKhoa = ten.contains(tuKhoaTimKiem)
                        || sdt.contains(tuKhoaTimKiem)
                        || bienSo.contains(tuKhoaTimKiem);
            }

            if (khopTrangThai && khopTuKhoa) {
                danhSachHienThi.add(s);
            }
        }

        adapter.notifyDataSetChanged();
        if (danhSachHienThi.isEmpty()) {
            rvShipper.setVisibility(View.GONE);
            tvTrongShipper.setVisibility(View.VISIBLE);
        } else {
            tvTrongShipper.setVisibility(View.GONE);
            rvShipper.setVisibility(View.VISIBLE);
        }
    }

    private void hienThiChiTietShipper(ApiService.ShipperApi s) {
        String tenTrangThai;
        if ("NGHI".equals(s.trang_thai)) {
            tenTrangThai = "Đang nghỉ (không nhận thêm đơn)";
        } else if ("BAN".equals(s.trang_thai)) {
            tenTrangThai = "Đang bận giao hàng";
        } else {
            tenTrangThai = "Đang rảnh";
        }

        String noiDung = "Mã shipper: #" + s.id + "\n"
                + "Họ tên: " + (s.ho_ten != null ? s.ho_ten : "Chưa rõ") + "\n"
                + "Số điện thoại: " + (s.sdt != null ? s.sdt : "Chưa có") + "\n"
                + "Biển số xe: " + (s.bien_so != null ? s.bien_so : "Chưa có") + "\n"
                + "Trạng thái: " + tenTrangThai + "\n"
                + "Đang cầm: " + s.so_don_dang_cam + " / " + s.so_don_toi_da + " đơn";

        AlertDialog.Builder builder = new AlertDialog.Builder(this)
                .setTitle("Thông tin Shipper")
                .setMessage(noiDung)
                .setNegativeButton("Đóng", null);

        if (s.sdt != null && !s.sdt.trim().isEmpty()) {
            builder.setPositiveButton("Gọi điện", (dialog, which) -> {
                Intent callIntent = new Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + s.sdt.trim()));
                startActivity(callIntent);
            });
        }
        builder.show();
    }

    private void hienThiLoiMang(String thongBao) {
        rvShipper.setVisibility(View.GONE);
        tvTrongShipper.setVisibility(View.GONE);
        layoutLoiShipper.setVisibility(View.VISIBLE);
        tvThongBaoLoiShipper.setText(thongBao);
        tvThongKeShipper.setText("Không tải được dữ liệu");
    }

    private void xuLyHetPhien() {
        getSharedPreferences("ChuotConPref", MODE_PRIVATE).edit().clear().apply();
        Toast.makeText(this, "Phiên đăng nhập đã hết hạn!", Toast.LENGTH_SHORT).show();
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}