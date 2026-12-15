package vn.edu.vhu.ltdd.appadmin;

import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;

import org.json.JSONObject;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class ChiTietDonActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private int donId;
    private String maVanDon, sdtNhan, trangThaiHienTai, token;

    private ProgressBar progressBarChiTiet;
    private EditText edtGhiChuXuLy;
    private MaterialCardView cardTrangThaiChiTiet;
    private TextView tvTrangThaiChiTiet;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_chi_tiet_don);

        token = getSharedPreferences("ChuotConPref", MODE_PRIVATE).getString("TOKEN", null);
        if (token == null || token.isEmpty()) {
            Toast.makeText(this, "Vui lòng đăng nhập lại!", Toast.LENGTH_SHORT).show();
            finish();
            return;
        }

        // Nhận dữ liệu đơn hàng truyền từ màn Giám sát
        Intent intent = getIntent();
        donId = intent.getIntExtra("DON_ID", -1);
        maVanDon = chuoiAnToan(intent.getStringExtra("MA_VAN_DON"), "Chưa rõ");
        String nguoiNhan = chuoiAnToan(intent.getStringExtra("NGUOI_NHAN"), "Chưa rõ");
        sdtNhan = chuoiAnToan(intent.getStringExtra("SDT_NHAN"), "");
        String diaChi = chuoiAnToan(intent.getStringExtra("DIA_CHI"), "");
        String phuongXa = chuoiAnToan(intent.getStringExtra("PHUONG_XA"), "");
        String trongLuong = chuoiAnToan(intent.getStringExtra("TRONG_LUONG"), "0");
        String tienCod = chuoiAnToan(intent.getStringExtra("TIEN_COD"), "0");
        trangThaiHienTai = chuoiAnToan(intent.getStringExtra("TRANG_THAI"), "CHUA_GAN");
        String tenShipper = chuoiAnToan(intent.getStringExtra("TEN_SHIPPER"), "Chưa gán");

        // Ánh xạ view
        progressBarChiTiet = findViewById(R.id.progressBarChiTiet);
        edtGhiChuXuLy = findViewById(R.id.edtGhiChuXuLy);
        cardTrangThaiChiTiet = findViewById(R.id.cardTrangThaiChiTiet);
        tvTrangThaiChiTiet = findViewById(R.id.tvTrangThaiChiTiet);

        TextView tvMaDon = findViewById(R.id.tvMaDonChiTiet);
        TextView tvNguoiNhan = findViewById(R.id.tvNguoiNhanChiTiet);
        TextView tvSdt = findViewById(R.id.tvSdtChiTiet);
        TextView tvDiaChi = findViewById(R.id.tvDiaChiChiTiet);
        TextView tvTrongLuong = findViewById(R.id.tvTrongLuongChiTiet);
        TextView tvTienCod = findViewById(R.id.tvTienCodChiTiet);
        TextView tvShipper = findViewById(R.id.tvShipperChiTiet);
        MaterialButton btnGoiKhach = findViewById(R.id.btnGoiKhach);

        LinearLayout layoutNutThatBai = findViewById(R.id.layoutNutThatBai);
        MaterialButton btnChoGiaoLai = findViewById(R.id.btnChoGiaoLai);
        MaterialButton btnHoanTra = findViewById(R.id.btnHoanTra);
        MaterialButton btnHuyDon = findViewById(R.id.btnHuyDonChiTiet);
        TextView tvKhongCoThaoTac = findViewById(R.id.tvKhongCoThaoTac);

        findViewById(R.id.btnQuayLaiChiTiet).setOnClickListener(v -> finish());

        // Đổ dữ liệu lên giao diện
        tvMaDon.setText("#" + maVanDon);
        tvNguoiNhan.setText(nguoiNhan);
        tvSdt.setText("SĐT: " + (!sdtNhan.isEmpty() ? sdtNhan : "Chưa có"));
        tvDiaChi.setText("Địa chỉ: " + diaChi + (!phuongXa.isEmpty() ? ", " + phuongXa : ""));
        tvTrongLuong.setText(trongLuong + " kg");
        tvTienCod.setText(DonHang.dinhDangTien(docSoNguyen(tienCod)));
        tvShipper.setText(tenShipper);
        ganMauTrangThai(trangThaiHienTai);

        // Nút gọi người nhận
        if (sdtNhan.isEmpty()) {
            btnGoiKhach.setVisibility(View.GONE);
        } else {
            btnGoiKhach.setOnClickListener(v -> {
                Intent callIntent = new Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + sdtNhan));
                startActivity(callIntent);
            });
        }

        // Hiển thị nút thao tác đúng theo quy tắc nghiệp vụ
        if ("THAT_BAI".equals(trangThaiHienTai)) {
            edtGhiChuXuLy.setVisibility(View.VISIBLE);
            layoutNutThatBai.setVisibility(View.VISIBLE);
            btnChoGiaoLai.setOnClickListener(v ->
                    xacNhanDoiTrangThai("CHO_GIAO_LAI",
                            "Xác nhận cho giao lại đơn #" + maVanDon + "?\n(Shipper cũ sẽ được gỡ để bàn điều phối gán lại)"));
            btnHoanTra.setOnClickListener(v ->
                    xacNhanDoiTrangThai("DA_HOAN_TRA",
                            "Xác nhận hoàn trả đơn #" + maVanDon + " về kho?"));
        } else if ("CHUA_GAN".equals(trangThaiHienTai)) {
            edtGhiChuXuLy.setVisibility(View.VISIBLE);
            btnHuyDon.setVisibility(View.VISIBLE);
            btnHuyDon.setOnClickListener(v ->
                    xacNhanDoiTrangThai("DA_HUY",
                            "Bạn có chắc chắn muốn hủy đơn #" + maVanDon + "?"));
        } else {
            tvKhongCoThaoTac.setVisibility(View.VISIBLE);
        }
    }

    private void xacNhanDoiTrangThai(String trangThaiMoi, String loiHoi) {
        new AlertDialog.Builder(this)
                .setTitle("Xác nhận thao tác")
                .setMessage(loiHoi)
                .setPositiveButton("Đồng ý", (d, w) -> goiApiCapNhat(trangThaiMoi))
                .setNegativeButton("Quay lại", null)
                .show();
    }

    private void goiApiCapNhat(String trangThaiMoi) {
        if (donId <= 0) {
            Toast.makeText(this, "Mã đơn không hợp lệ!", Toast.LENGTH_SHORT).show();
            return;
        }

        String ghiChu = edtGhiChuXuLy.getText() != null ? edtGhiChuXuLy.getText().toString().trim() : "";
        if (ghiChu.isEmpty()) {
            ghiChu = "Điều phối xử lý từ màn chi tiết";
        }

        progressBarChiTiet.setVisibility(View.VISIBLE);
        Log.d(TAG, "PATCH /don-giao/" + donId + "/trang-thai -> " + trangThaiMoi);

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        ApiService.CapNhatTrangThaiRequest body = new ApiService.CapNhatTrangThaiRequest(trangThaiMoi, ghiChu);

        apiService.capNhatTrangThaiDon("Bearer " + token, donId, body).enqueue(new Callback<Object>() {
            @Override
            public void onResponse(Call<Object> call, Response<Object> response) {
                progressBarChiTiet.setVisibility(View.GONE);
                if (response.isSuccessful()) {
                    Toast.makeText(ChiTietDonActivity.this, "Cập nhật trạng thái thành công!", Toast.LENGTH_SHORT).show();
                    finish(); // Quay về TheoDoiDonActivity (onRestart tự tải lại danh sách mới)
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    String loi = docThongBaoLoi(response);
                    Toast.makeText(ChiTietDonActivity.this,
                            loi != null ? loi : "Không thể cập nhật (Mã: " + response.code() + ")",
                            Toast.LENGTH_LONG).show();
                }
            }

            @Override
            public void onFailure(Call<Object> call, Throwable t) {
                progressBarChiTiet.setVisibility(View.GONE);
                Log.e(TAG, "Lỗi mạng khi cập nhật đơn chi tiết", t);
                Toast.makeText(ChiTietDonActivity.this, "Mất kết nối mạng, vui lòng thử lại!", Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void ganMauTrangThai(String tt) {
        if ("DA_GAN".equals(tt)) {
            tvTrangThaiChiTiet.setText("Đã gán");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#DBEAFE"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#1D4ED8"));
        } else if ("DA_LAY_HANG".equals(tt)) {
            tvTrangThaiChiTiet.setText("Đã lấy hàng");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#E0E7FF"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#4338CA"));
        } else if ("DANG_GIAO".equals(tt)) {
            tvTrangThaiChiTiet.setText("Đang giao");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEF3C7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#B45309"));
        } else if ("THANH_CONG".equals(tt)) {
            tvTrangThaiChiTiet.setText("Thành công");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#DCFCE7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#15803D"));
        } else if ("CHO_GIAO_LAI".equals(tt)) {
            tvTrangThaiChiTiet.setText("Chờ giao lại");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEF9C3"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#A16207"));
        } else if ("THAT_BAI".equals(tt)) {
            tvTrangThaiChiTiet.setText("Thất bại");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEE2E2"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#B91C1C"));
        } else if ("DA_HOAN_TRA".equals(tt)) {
            tvTrangThaiChiTiet.setText("Đã hoàn trả");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FCE7F3"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#9D174D"));
        } else if ("DA_HUY".equals(tt)) {
            tvTrangThaiChiTiet.setText("Đã hủy");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#E4E4E7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#3F3F46"));
        } else {
            tvTrangThaiChiTiet.setText("Chưa gán");
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FFEDD5"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#C2410C"));
        }
    }

    private String docThongBaoLoi(Response<?> response) {
        try {
            if (response.errorBody() != null) {
                JSONObject json = new JSONObject(response.errorBody().string());
                if (json.has("loi")) return json.getString("loi");
            }
        } catch (Exception e) {
            Log.e(TAG, "Không đọc được errorBody", e);
        }
        return null;
    }

    private String chuoiAnToan(String giaTri, String macDinh) {
        return (giaTri != null && !giaTri.trim().isEmpty()) ? giaTri.trim() : macDinh;
    }

    private int docSoNguyen(String chuoi) {
        try {
            return (int) Double.parseDouble(chuoi);
        } catch (Exception ignored) {
            return 0;
        }
    }

    private void xuLyHetPhien() {
        getSharedPreferences("ChuotConPref", MODE_PRIVATE).edit().clear().apply();
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}