package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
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

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class ChiTietDonActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private int donId;
    private String maVanDon, sdtNhan, trangThaiHienTai, token;
    private ApiService.DonHangChiTietApi donChiTiet;

    private ProgressBar progressBarChiTiet;
    private EditText edtGhiChuXuLy;
    private MaterialCardView cardTrangThaiChiTiet;
    private TextView tvTrangThaiChiTiet, tvMaDon, tvNguoiNhan, tvSdt, tvDiaChi;
    private TextView tvTrongLuong, tvTienCod, tvShipper, tvKhongCoThaoTac;
    private LinearLayout layoutNutThatBai, layoutLichSuDon;
    private MaterialButton btnGoiKhach, btnSuaDon, btnChoGiaoLai, btnHoanTra, btnHuyDon;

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

        // Nhận dữ liệu ban đầu từ màn Giám sát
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

        tvMaDon = findViewById(R.id.tvMaDonChiTiet);
        tvNguoiNhan = findViewById(R.id.tvNguoiNhanChiTiet);
        tvSdt = findViewById(R.id.tvSdtChiTiet);
        tvDiaChi = findViewById(R.id.tvDiaChiChiTiet);
        tvTrongLuong = findViewById(R.id.tvTrongLuongChiTiet);
        tvTienCod = findViewById(R.id.tvTienCodChiTiet);
        tvShipper = findViewById(R.id.tvShipperChiTiet);
        btnGoiKhach = findViewById(R.id.btnGoiKhach);

        layoutNutThatBai = findViewById(R.id.layoutNutThatBai);
        btnSuaDon = findViewById(R.id.btnSuaDonChiTiet);
        btnChoGiaoLai = findViewById(R.id.btnChoGiaoLai);
        btnHoanTra = findViewById(R.id.btnHoanTra);
        btnHuyDon = findViewById(R.id.btnHuyDonChiTiet);
        tvKhongCoThaoTac = findViewById(R.id.tvKhongCoThaoTac);
        layoutLichSuDon = findViewById(R.id.layoutLichSuDon);

        findViewById(R.id.btnQuayLaiChiTiet).setOnClickListener(v -> finish());

        hienThiThongTinCoBan(nguoiNhan, sdtNhan, diaChi, phuongXa, trongLuong, tienCod, tenShipper);
        capNhatNutThaoTac();
        taiChiTietDonTuServer();
    }

    @Override
    protected void onRestart() {
        super.onRestart();
        // Sau khi Sửa đơn quay lại, tải lại thông tin & lịch sử mới nhất
        taiChiTietDonTuServer();
    }

    private void hienThiThongTinCoBan(String nguoiNhan, String sdt, String diaChi, String phuongXa,
                                      String trongLuong, String tienCod, String tenShipper) {
        tvMaDon.setText("#" + maVanDon);
        tvNguoiNhan.setText(nguoiNhan);
        tvSdt.setText("SĐT: " + (!sdt.isEmpty() ? sdt : "Chưa có"));
        tvDiaChi.setText("Địa chỉ: " + diaChi);
        tvTrongLuong.setText(trongLuong + " kg");
        tvTienCod.setText(DonHang.dinhDangTien(docSoNguyen(tienCod)));
        tvShipper.setText(tenShipper);
        ganMauTrangThai(trangThaiHienTai);

        if (sdt.isEmpty()) {
            btnGoiKhach.setVisibility(View.GONE);
        } else {
            btnGoiKhach.setVisibility(View.VISIBLE);
            btnGoiKhach.setOnClickListener(v -> {
                Intent callIntent = new Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + sdt));
                startActivity(callIntent);
            });
        }
    }

    private void capNhatNutThaoTac() {
        edtGhiChuXuLy.setVisibility(View.GONE);
        btnSuaDon.setVisibility(View.GONE);
        layoutNutThatBai.setVisibility(View.GONE);
        btnHuyDon.setVisibility(View.GONE);
        tvKhongCoThaoTac.setVisibility(View.GONE);

        // Nút Sửa đơn: đúng quy tắc DUOC_SUA = CHUA_GAN, DA_GAN, CHO_GIAO_LAI (donGiao.js)
        if (("CHUA_GAN".equals(trangThaiHienTai)
                || "DA_GAN".equals(trangThaiHienTai)
                || "CHO_GIAO_LAI".equals(trangThaiHienTai)) && donChiTiet != null) {
            btnSuaDon.setVisibility(View.VISIBLE);
            btnSuaDon.setOnClickListener(v -> moManSuaDon());
        }

        if ("THAT_BAI".equals(trangThaiHienTai)) {
            edtGhiChuXuLy.setVisibility(View.VISIBLE);
            edtGhiChuXuLy.setHint("Ghi chú xử lý (không bắt buộc)...");
            layoutNutThatBai.setVisibility(View.VISIBLE);
            btnChoGiaoLai.setOnClickListener(v ->
                    xacNhanDoiTrangThai("CHO_GIAO_LAI",
                            "Xác nhận cho giao lại đơn #" + maVanDon + "?\n(Shipper cũ sẽ được gỡ để bàn điều phối gán lại)"));
            btnHoanTra.setOnClickListener(v ->
                    xacNhanDoiTrangThai("DA_HOAN_TRA",
                            "Xác nhận hoàn trả đơn #" + maVanDon + " về kho?"));
        } else if ("CHUA_GAN".equals(trangThaiHienTai) || "DA_GAN".equals(trangThaiHienTai)) {
            // Cho phép hủy khi shipper chưa lấy hàng (CHUA_GAN hoặc DA_GAN), bắt buộc lý do
            edtGhiChuXuLy.setVisibility(View.VISIBLE);
            edtGhiChuXuLy.setHint("Nhập lý do hủy đơn (bắt buộc)...");
            btnHuyDon.setVisibility(View.VISIBLE);
            btnHuyDon.setOnClickListener(v -> {
                String lyDo = edtGhiChuXuLy.getText() != null ? edtGhiChuXuLy.getText().toString().trim() : "";
                if (lyDo.isEmpty()) {
                    edtGhiChuXuLy.setError("Hủy đơn phải ghi lý do");
                    edtGhiChuXuLy.requestFocus();
                    return;
                }
                xacNhanDoiTrangThai("DA_HUY", "Bạn có chắc chắn muốn hủy đơn #" + maVanDon + "?");
            });
        } else if (btnSuaDon.getVisibility() != View.VISIBLE) {
            tvKhongCoThaoTac.setVisibility(View.VISIBLE);
        }
    }

    private void taiChiTietDonTuServer() {
        if (donId <= 0) return;
        progressBarChiTiet.setVisibility(View.VISIBLE);
        Log.d(TAG, "Gọi GET /don-giao/" + donId);

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layChiTietDon("Bearer " + token, donId).enqueue(new Callback<ApiService.DonHangChiTietApi>() {
            @Override
            public void onResponse(Call<ApiService.DonHangChiTietApi> call, Response<ApiService.DonHangChiTietApi> response) {
                progressBarChiTiet.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    donChiTiet = response.body();
                    maVanDon = chuoiAnToan(donChiTiet.ma_van_don, maVanDon);
                    sdtNhan = chuoiAnToan(donChiTiet.sdt_nhan, sdtNhan);
                    trangThaiHienTai = chuoiAnToan(donChiTiet.trang_thai, trangThaiHienTai);

                    String shipperHienThi = chuoiAnToan(donChiTiet.ten_shipper, "Chưa gán");
                    if (donChiTiet.sdt_shipper != null && !donChiTiet.sdt_shipper.isEmpty()) {
                        shipperHienThi += " (" + donChiTiet.sdt_shipper + ")";
                    }

                    hienThiThongTinCoBan(
                            chuoiAnToan(donChiTiet.nguoi_nhan, "Chưa rõ"),
                            sdtNhan,
                            chuoiAnToan(donChiTiet.dia_chi, ""),
                            chuoiAnToan(donChiTiet.phuong_xa, ""),
                            chuoiAnToan(donChiTiet.trong_luong, "0"),
                            chuoiAnToan(donChiTiet.tien_cod, "0"),
                            shipperHienThi
                    );
                    capNhatNutThaoTac();
                    hienThiLichSuTrangThai(donChiTiet.lichSu);
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    veThongBaoLichSu("Không tải được lịch sử trạng thái (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(Call<ApiService.DonHangChiTietApi> call, Throwable t) {
                progressBarChiTiet.setVisibility(View.GONE);
                Log.e(TAG, "Lỗi tải chi tiết đơn", t);
                veThongBaoLichSu("Mất kết nối mạng, chưa tải được lịch sử.");
            }
        });
    }

    private void moManSuaDon() {
        if (donChiTiet == null) return;
        Intent intent = new Intent(this, TaoSuaDonActivity.class);
        intent.putExtra("DON_ID", donChiTiet.id);
        intent.putExtra("MA_VAN_DON", donChiTiet.ma_van_don);
        intent.putExtra("NGUOI_NHAN", donChiTiet.nguoi_nhan);
        intent.putExtra("SDT_NHAN", donChiTiet.sdt_nhan);
        intent.putExtra("DIA_CHI", donChiTiet.dia_chi);
        intent.putExtra("KHU_VUC_ID", donChiTiet.khu_vuc_id != null ? donChiTiet.khu_vuc_id : -1);
        intent.putExtra("TRONG_LUONG", donChiTiet.trong_luong);
        intent.putExtra("TIEN_COD", String.valueOf(docSoNguyen(chuoiAnToan(donChiTiet.tien_cod, "0"))));
        intent.putExtra("HAN_GIAO", donChiTiet.han_giao);
        intent.putExtra("NGUOI_GUI", donChiTiet.nguoi_gui);
        intent.putExtra("DIA_CHI_LAY", donChiTiet.dia_chi_lay);
        intent.putExtra("GHI_CHU", donChiTiet.ghi_chu);
        startActivity(intent);
    }

    private void hienThiLichSuTrangThai(List<ApiService.LichSuTrangThaiApi> lichSu) {
        layoutLichSuDon.removeAllViews();
        if (lichSu == null || lichSu.isEmpty()) {
            veThongBaoLichSu("Chưa có lịch sử cập nhật nào.");
            return;
        }

        for (int i = 0; i < lichSu.size(); i++) {
            ApiService.LichSuTrangThaiApi ls = lichSu.get(i);

            LinearLayout item = new LinearLayout(this);
            item.setOrientation(LinearLayout.VERTICAL);
            item.setPadding(0, dp(8), 0, dp(8));

            TextView tvDong1 = new TextView(this);
            tvDong1.setText("• " + tenTrangThai(ls.trang_thai) + "  (" + dinhDangGioVN(ls.thoi_diem) + ")");
            tvDong1.setTextColor(Color.parseColor("#18181B"));
            tvDong1.setTextSize(13.5f);
            tvDong1.setTypeface(null, Typeface.BOLD);
            item.addView(tvDong1);

            String nguoi = chuoiAnToan(ls.ten_nguoi_cap_nhat, "Hệ thống");
            TextView tvDong2 = new TextView(this);
            tvDong2.setText("Người thực hiện: " + nguoi);
            tvDong2.setTextColor(Color.parseColor("#71717A"));
            tvDong2.setTextSize(12.5f);
            item.addView(tvDong2);

            if (ls.ghi_chu != null && !ls.ghi_chu.trim().isEmpty()) {
                TextView tvGhiChu = new TextView(this);
                tvGhiChu.setText("Ghi chú: " + ls.ghi_chu.trim());
                tvGhiChu.setTextColor(Color.parseColor("#52525B"));
                tvGhiChu.setTextSize(12.5f);
                item.addView(tvGhiChu);
            }

            if (ls.anh_url != null && !ls.anh_url.trim().isEmpty()) {
                TextView tvAnh = new TextView(this);
                tvAnh.setText("Xem ảnh bằng chứng");
                tvAnh.setTextColor(Color.parseColor("#2563EB"));
                tvAnh.setTextSize(13f);
                tvAnh.setTypeface(null, Typeface.BOLD);
                tvAnh.setPadding(0, dp(3), 0, 0);
                String url = ls.anh_url.trim();
                tvAnh.setOnClickListener(v -> startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url))));
                item.addView(tvAnh);
            }

            layoutLichSuDon.addView(item);

            if (i < lichSu.size() - 1) {
                View keNgang = new View(this);
                keNgang.setLayoutParams(new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, dp(1)));
                keNgang.setBackgroundColor(Color.parseColor("#F0EBE1"));
                layoutLichSuDon.addView(keNgang);
            }
        }
    }

    private void veThongBaoLichSu(String msg) {
        layoutLichSuDon.removeAllViews();
        TextView tv = new TextView(this);
        tv.setText(msg);
        tv.setTextColor(Color.parseColor("#71717A"));
        tv.setTextSize(13f);
        layoutLichSuDon.addView(tv);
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
                    AppDataCache.danhDauDonThayDoi();
                    finish();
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

    private String tenTrangThai(String tt) {
        if ("DA_GAN".equals(tt)) return "Đã gán";
        if ("DA_LAY_HANG".equals(tt)) return "Đã lấy hàng";
        if ("DANG_GIAO".equals(tt)) return "Đang giao";
        if ("THANH_CONG".equals(tt)) return "Thành công";
        if ("CHO_GIAO_LAI".equals(tt)) return "Chờ giao lại";
        if ("THAT_BAI".equals(tt)) return "Thất bại";
        if ("DA_HOAN_TRA".equals(tt)) return "Đã hoàn trả";
        if ("DA_HUY".equals(tt)) return "Đã hủy";
        return "Chưa gán";
    }

    private void ganMauTrangThai(String tt) {
        tvTrangThaiChiTiet.setText(tenTrangThai(tt));
        if ("DA_GAN".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#DBEAFE"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#1D4ED8"));
        } else if ("DA_LAY_HANG".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#E0E7FF"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#4338CA"));
        } else if ("DANG_GIAO".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEF3C7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#B45309"));
        } else if ("THANH_CONG".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#DCFCE7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#15803D"));
        } else if ("CHO_GIAO_LAI".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEF9C3"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#A16207"));
        } else if ("THAT_BAI".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FEE2E2"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#B91C1C"));
        } else if ("DA_HOAN_TRA".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FCE7F3"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#9D174D"));
        } else if ("DA_HUY".equals(tt)) {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#E4E4E7"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#3F3F46"));
        } else {
            cardTrangThaiChiTiet.setCardBackgroundColor(Color.parseColor("#FFEDD5"));
            tvTrangThaiChiTiet.setTextColor(Color.parseColor("#C2410C"));
        }
    }

    private String dinhDangGioVN(String iso) {
        if (iso == null || iso.length() < 19) return "";
        try {
            SimpleDateFormat in = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
            in.setTimeZone(TimeZone.getTimeZone("UTC"));
            Date date = in.parse(iso.substring(0, 19));
            if (date != null) {
                SimpleDateFormat out = new SimpleDateFormat("dd/MM HH:mm", Locale.US);
                out.setTimeZone(TimeZone.getTimeZone("GMT+7"));
                return out.format(date);
            }
        } catch (Exception ignored) {}
        return iso.substring(0, 16).replace("T", " ");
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

    private int dp(int giaTri) {
        return Math.round(giaTri * getResources().getDisplayMetrics().density);
    }

    private void xuLyHetPhien() {
        getSharedPreferences("ChuotConPref", MODE_PRIVATE).edit().clear().apply();
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}