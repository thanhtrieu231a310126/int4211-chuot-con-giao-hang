package vn.edu.vhu.ltdd.appadmin;

import android.content.Intent;
import android.graphics.Color;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;

import com.github.mikephil.charting.charts.PieChart;
import com.github.mikephil.charting.components.Legend;
import com.github.mikephil.charting.data.PieData;
import com.github.mikephil.charting.data.PieDataSet;
import com.github.mikephil.charting.data.PieEntry;
import com.github.mikephil.charting.formatter.ValueFormatter;
import com.google.android.material.card.MaterialCardView;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

public class BaoCaoActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private ProgressBar progressBarBaoCao;
    private ScrollView scrollBaoCao;
    private TextView tvTrangThaiBaoCao, tvKpiTongDon, tvKpiTyLe, tvKpiTongCod;
    private PieChart pieChartDonHang;
    private LinearLayout layoutDanhSachCod;

    private String token;
    private final List<ApiService.DonHangApi> tatCaDon = new ArrayList<>();
    private final List<ApiService.ShipperApi> tatCaShipper = new ArrayList<>();

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_bao_cao);

        // Ánh xạ các View
        progressBarBaoCao = findViewById(R.id.progressBarBaoCao);
        scrollBaoCao = findViewById(R.id.scrollBaoCao);
        tvTrangThaiBaoCao = findViewById(R.id.tvTrangThaiBaoCao);
        tvKpiTongDon = findViewById(R.id.tvKpiTongDon);
        tvKpiTyLe = findViewById(R.id.tvKpiTyLe);
        tvKpiTongCod = findViewById(R.id.tvKpiTongCod);
        pieChartDonHang = findViewById(R.id.pieChartDonHang);
        layoutDanhSachCod = findViewById(R.id.layoutDanhSachCod);

        findViewById(R.id.btnQuayLai).setOnClickListener(v -> finish());

        token = getSharedPreferences("ChuotConPref", MODE_PRIVATE).getString("TOKEN", null);
        if (token == null || token.isEmpty()) {
            Toast.makeText(this, "Vui lòng đăng nhập lại!", Toast.LENGTH_SHORT).show();
            finish();
            return;
        }

        taiDuLieuBaoCao();
    }

    // Bước 1: Tải toàn bộ danh sách đơn hàng từ Render
    private void taiDuLieuBaoCao() {
        progressBarBaoCao.setVisibility(View.VISIBLE);
        scrollBaoCao.setVisibility(View.GONE);
        tvTrangThaiBaoCao.setText("Đang tổng hợp số liệu từ Render...");
        Log.d(TAG, "Bắt đầu tải dữ liệu báo cáo & đối soát COD");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachDon("Bearer " + token, null).enqueue(new Callback<List<ApiService.DonHangApi>>() {
            @Override
            public void onResponse(Call<List<ApiService.DonHangApi>> call, Response<List<ApiService.DonHangApi>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    tatCaDon.clear();
                    tatCaDon.addAll(response.body());
                    taiDanhSachShipper(); // Tải tiếp danh sách Shipper để đối soát COD
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    hienLoi("Lỗi tải đơn hàng (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(Call<List<ApiService.DonHangApi>> call, Throwable t) {
                Log.e(TAG, "Lỗi mạng khi tải báo cáo: " + t.getMessage(), t);
                hienLoi("Không thể kết nối máy chủ Render!");
            }
        });
    }

    // Bước 2: Tải danh sách Shipper để tính tiền COD cho từng người
    private void taiDanhSachShipper() {
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachShipper("Bearer " + token).enqueue(new Callback<List<ApiService.ShipperApi>>() {
            @Override
            public void onResponse(Call<List<ApiService.ShipperApi>> call, Response<List<ApiService.ShipperApi>> response) {
                progressBarBaoCao.setVisibility(View.GONE);
                scrollBaoCao.setVisibility(View.VISIBLE);

                if (response.isSuccessful() && response.body() != null) {
                    tatCaShipper.clear();
                    tatCaShipper.addAll(response.body());
                    hienThiKpiVaBieuDo();
                    hienThiBangCodTheoShipper();
                    tvTrangThaiBaoCao.setText("Cập nhật theo " + tatCaDon.size() + " đơn và " + tatCaShipper.size() + " Shipper");
                } else {
                    hienLoi("Lỗi tải Shipper (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(Call<List<ApiService.ShipperApi>> call, Throwable t) {
                Log.e(TAG, "Lỗi mạng khi tải Shipper báo cáo: " + t.getMessage(), t);
                hienLoi("Lỗi mạng khi tải danh sách Shipper!");
            }
        });
    }

    // Tính 3 chỉ số KPI và vẽ biểu đồ tròn MPAndroidChart
    private void hienThiKpiVaBieuDo() {
        int chuaGan = 0, daGan = 0, dangGiao = 0, thanhCong = 0, thatBai = 0, daHuy = 0;
        int tongCodDaThu = 0;

        for (ApiService.DonHangApi don : tatCaDon) {
            String tt = don.trang_thai != null ? don.trang_thai : "CHUA_GAN";
            int cod = docTienCod(don.tien_cod);

            if ("CHUA_GAN".equals(tt) || "CHO_GIAO_LAI".equals(tt)) {
                chuaGan++;
            } else if ("DA_GAN".equals(tt)) {
                daGan++;
            } else if ("DA_LAY_HANG".equals(tt) || "DANG_GIAO".equals(tt)) {
                dangGiao++;
            } else if ("THANH_CONG".equals(tt)) {
                thanhCong++;
                tongCodDaThu += cod; // COD chỉ tính cho đơn THANH_CONG
            } else if ("THAT_BAI".equals(tt) || "DA_HOAN_TRA".equals(tt)) {
                thatBai++;
            } else if ("DA_HUY".equals(tt)) {
                daHuy++;
            }
        }

        // Cập nhật 3 ô KPI
        tvKpiTongDon.setText(String.valueOf(tatCaDon.size()));
        int tongKetThuc = thanhCong + thatBai;
        int tyLe = tongKetThuc > 0 ? Math.round((thanhCong * 100f) / tongKetThuc) : 0;
        tvKpiTyLe.setText(tyLe + "%");
        tvKpiTongCod.setText(DonHang.dinhDangTien(tongCodDaThu));

        // Chuẩn bị dữ liệu vẽ Biểu đồ tròn (chỉ thêm nhóm có số lượng > 0 cho đỡ chồng chữ)
        List<PieEntry> entries = new ArrayList<>();
        List<Integer> colors = new ArrayList<>();

        if (chuaGan > 0) {
            entries.add(new PieEntry(chuaGan, "Chờ gán (" + chuaGan + ")"));
            colors.add(Color.parseColor("#F97316")); // Cam Chuột Con
        }
        if (daGan > 0) {
            entries.add(new PieEntry(daGan, "Đã gán (" + daGan + ")"));
            colors.add(Color.parseColor("#3B82F6")); // Xanh dương
        }
        if (dangGiao > 0) {
            entries.add(new PieEntry(dangGiao, "Đang giao (" + dangGiao + ")"));
            colors.add(Color.parseColor("#EAB308")); // Vàng
        }
        if (thanhCong > 0) {
            entries.add(new PieEntry(thanhCong, "Thành công (" + thanhCong + ")"));
            colors.add(Color.parseColor("#16A34A")); // Xanh lá
        }
        if (thatBai > 0) {
            entries.add(new PieEntry(thatBai, "Thất bại (" + thatBai + ")"));
            colors.add(Color.parseColor("#DC2626")); // Đỏ
        }
        if (daHuy > 0) {
            entries.add(new PieEntry(daHuy, "Đã hủy (" + daHuy + ")"));
            colors.add(Color.parseColor("#71717A")); // Xám
        }

        if (entries.isEmpty()) {
            pieChartDonHang.clear();
            pieChartDonHang.setNoDataText("Chưa có dữ liệu đơn hàng");
            return;
        }

        PieDataSet dataSet = new PieDataSet(entries, "");
        dataSet.setColors(colors);
        dataSet.setSliceSpace(3f);
        dataSet.setValueTextColor(Color.WHITE);
        dataSet.setValueTextSize(12f);

        PieData pieData = new PieData(dataSet);
        pieData.setValueFormatter(new ValueFormatter() {
            @Override
            public String getFormattedValue(float value) {
                return String.format(Locale.getDefault(), "%.0f%%", value);
            }
        });

        pieChartDonHang.setData(pieData);
        pieChartDonHang.setUsePercentValues(true);
        pieChartDonHang.getDescription().setEnabled(false);
        pieChartDonHang.setDrawEntryLabels(false); // Ẩn chữ trên lát cắt, dùng chú thích bên dưới cho gọn
        pieChartDonHang.setHoleRadius(52f);
        pieChartDonHang.setTransparentCircleRadius(57f);
        pieChartDonHang.setHoleColor(Color.parseColor("#FFFDF9"));
        pieChartDonHang.setCenterText(tatCaDon.size() + "\nĐơn hàng");
        pieChartDonHang.setCenterTextSize(15f);
        pieChartDonHang.setCenterTextColor(Color.parseColor("#18181B"));

        Legend legend = pieChartDonHang.getLegend();
        legend.setVerticalAlignment(Legend.LegendVerticalAlignment.BOTTOM);
        legend.setHorizontalAlignment(Legend.LegendHorizontalAlignment.CENTER);
        legend.setOrientation(Legend.LegendOrientation.HORIZONTAL);
        legend.setWordWrapEnabled(true);
        legend.setTextColor(Color.parseColor("#52525B"));
        legend.setTextSize(12f);

        pieChartDonHang.animateY(800);
        pieChartDonHang.invalidate();
    }

    // Tổng hợp tiền COD phải nộp và tiền COD đang đi giao cho từng Shipper
    private void hienThiBangCodTheoShipper() {
        layoutDanhSachCod.removeAllViews();

        for (ApiService.ShipperApi s : tatCaShipper) {
            int soDonThanhCong = 0;
            int codPhaiNop = 0;
            int codDangGiao = 0;

            for (ApiService.DonHangApi don : tatCaDon) {
                boolean dungShipper = (don.shipper_id != null && don.shipper_id == s.id)
                        || (s.ho_ten != null && s.ho_ten.equals(don.ten_shipper));

                if (!dungShipper) continue;

                int cod = docTienCod(don.tien_cod);
                String tt = don.trang_thai != null ? don.trang_thai : "";

                if ("THANH_CONG".equals(tt)) {
                    soDonThanhCong++;
                    codPhaiNop += cod;
                } else if ("DA_GAN".equals(tt) || "DA_LAY_HANG".equals(tt) || "DANG_GIAO".equals(tt)) {
                    codDangGiao += cod;
                }
            }

            themTheShipperCod(s, soDonThanhCong, codPhaiNop, codDangGiao);
        }
    }

    // Tạo thẻ CardView đẹp hiển thị COD của một Shipper
    private void themTheShipperCod(ApiService.ShipperApi s, int soDonThanhCong, int codPhaiNop, int codDangGiao) {
        MaterialCardView card = new MaterialCardView(this);
        LinearLayout.LayoutParams cardParams = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
        );
        cardParams.setMargins(0, 0, 0, dp(10));
        card.setLayoutParams(cardParams);
        card.setRadius(dp(14));
        card.setCardElevation(0);
        card.setStrokeWidth(dp(1));
        card.setStrokeColor(Color.parseColor("#F0EBE1"));
        card.setCardBackgroundColor(Color.parseColor("#FFFDF9"));

        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(16), dp(12), dp(16), dp(12));

        // Dòng 1: Tên Shipper & Biển số
        TextView tvTen = new TextView(this);
        tvTen.setText(s.ho_ten + " · " + (s.bien_so != null ? s.bien_so : ""));
        tvTen.setTextColor(Color.parseColor("#18181B"));
        tvTen.setTextSize(15f);
        tvTen.setTypeface(null, android.graphics.Typeface.BOLD);
        box.addView(tvTen);

        // Dòng 2: Số đơn đang cầm & Đơn đã hoàn thành
        TextView tvDon = new TextView(this);
        tvDon.setText("Đang cầm: " + s.so_don_dang_cam + "/" + s.so_don_toi_da
                + " đơn · Giao thành công: " + soDonThanhCong + " đơn");
        tvDon.setTextColor(Color.parseColor("#71717A"));
        tvDon.setTextSize(12.5f);
        tvDon.setPadding(0, dp(4), 0, dp(4));
        box.addView(tvDon);

        // Dòng 3: Tiền COD đã thu (cần nộp) & Tiền COD đang trên đường giao
        TextView tvTien = new TextView(this);
        tvTien.setText("COD phải nộp: " + DonHang.dinhDangTien(codPhaiNop)
                + "   |   Đang giao: " + DonHang.dinhDangTien(codDangGiao));
        tvTien.setTextColor(Color.parseColor("#C2410C"));
        tvTien.setTextSize(13f);
        tvTien.setTypeface(null, android.graphics.Typeface.BOLD);
        box.addView(tvTien);

        card.addView(box);
        layoutDanhSachCod.addView(card);
    }

    private int docTienCod(String chuoiCod) {
        try {
            if (chuoiCod != null) return (int) Double.parseDouble(chuoiCod);
        } catch (Exception ignored) {}
        return 0;
    }

    private int dp(int giaTri) {
        return Math.round(giaTri * getResources().getDisplayMetrics().density);
    }

    private void hienLoi(String thongBao) {
        progressBarBaoCao.setVisibility(View.GONE);
        tvTrangThaiBaoCao.setText(thongBao);
        Toast.makeText(this, thongBao, Toast.LENGTH_SHORT).show();
    }

    private void xuLyHetPhien() {
        getSharedPreferences("ChuotConPref", MODE_PRIVATE).edit().clear().apply();
        Intent intent = new Intent(this, LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        finish();
    }
}