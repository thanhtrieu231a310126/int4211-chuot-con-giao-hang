package vn.edu.vhu.ltdd.chuotcon.admin;

import android.app.DatePickerDialog;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.os.Bundle;
import android.text.InputType;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;

import com.github.mikephil.charting.charts.PieChart;
import com.github.mikephil.charting.components.Legend;
import com.github.mikephil.charting.data.PieData;
import com.github.mikephil.charting.data.PieDataSet;
import com.github.mikephil.charting.data.PieEntry;
import com.github.mikephil.charting.formatter.ValueFormatter;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class BaoCaoFragment extends Fragment {

    private static final String TAG = "ChuotCon_Admin";

    private ProgressBar progressBarBaoCao;
    private ScrollView scrollBaoCao;
    private LinearLayout layoutLoiBaoCao, layoutDanhSachCod, layoutPhieuDoiSoat, layoutHieuSuatKhuVuc;
    private TextView tvTrangThaiBaoCao, tvLoiBaoCao, tvKpiTongDon, tvKpiTyLe, tvKpiTongCod;
    private TextView tvTieuDeHieuSuat, tvHieuSuatTong;
    private PieChart pieChartDonHang;

    private String token;
    private final List<ApiService.DonHangApi> tatCaDon = new ArrayList<>();
    private final List<ApiService.ShipperApi> tatCaShipper = new ArrayList<>();

    @Nullable
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container,
                             @Nullable Bundle savedInstanceState) {
        return inflater.inflate(R.layout.fragment_bao_cao, container, false);
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);

        progressBarBaoCao = view.findViewById(R.id.progressBarBaoCao);
        scrollBaoCao = view.findViewById(R.id.scrollBaoCao);
        layoutLoiBaoCao = view.findViewById(R.id.layoutLoiBaoCao);
        tvLoiBaoCao = view.findViewById(R.id.tvLoiBaoCao);
        tvTrangThaiBaoCao = view.findViewById(R.id.tvTrangThaiBaoCao);
        tvKpiTongDon = view.findViewById(R.id.tvKpiTongDon);
        tvKpiTyLe = view.findViewById(R.id.tvKpiTyLe);
        tvKpiTongCod = view.findViewById(R.id.tvKpiTongCod);
        pieChartDonHang = view.findViewById(R.id.pieChartDonHang);
        tvTieuDeHieuSuat = view.findViewById(R.id.tvTieuDeHieuSuat);
        tvHieuSuatTong = view.findViewById(R.id.tvHieuSuatTong);
        layoutHieuSuatKhuVuc = view.findViewById(R.id.layoutHieuSuatKhuVuc);
        layoutPhieuDoiSoat = view.findViewById(R.id.layoutPhieuDoiSoat);
        layoutDanhSachCod = view.findViewById(R.id.layoutDanhSachCod);

        view.findViewById(R.id.btnLamMoiBaoCao).setOnClickListener(v -> taiDuLieuBaoCao());
        view.findViewById(R.id.btnThuLaiBaoCao).setOnClickListener(v -> taiDuLieuBaoCao());
        view.findViewById(R.id.btnLapPhieuDoiSoat).setOnClickListener(v -> moDialogLapPhieuDoiSoat());

        token = requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE).getString("TOKEN", null);
    }

    @Override
    public void onResume() {
        super.onResume();
        if (token != null && !token.isEmpty()) {
            if (!AppDataCache.canTaiLaiDon
                    && !AppDataCache.canTaiLaiShipper
                    && !AppDataCache.canTaiLaiBaoCao
                    && !AppDataCache.danhSachDon.isEmpty()
                    && !AppDataCache.danhSachShipper.isEmpty()
                    && AppDataCache.baoCaoHieuSuat != null) {
                progressBarBaoCao.setVisibility(View.GONE);
                layoutLoiBaoCao.setVisibility(View.GONE);
                scrollBaoCao.setVisibility(View.VISIBLE);
                tatCaDon.clear();
                tatCaDon.addAll(AppDataCache.danhSachDon);
                tatCaShipper.clear();
                tatCaShipper.addAll(AppDataCache.danhSachShipper);
                hienThiKpiVaBieuDo();
                hienThiBangCodTheoShipper();
                tvTrangThaiBaoCao.setText("Cập nhật theo " + tatCaDon.size() + " đơn và " + tatCaShipper.size() + " Shipper");
                hienThiHieuSuat(AppDataCache.baoCaoHieuSuat);
                hienThiDanhSachPhieuDoiSoat(AppDataCache.danhSachDoiSoat);
            } else {
                taiDuLieuBaoCao();
            }
        }
    }

    private void taiDuLieuBaoCao() {
        progressBarBaoCao.setVisibility(View.VISIBLE);
        layoutLoiBaoCao.setVisibility(View.GONE);
        scrollBaoCao.setVisibility(View.GONE);
        tvTrangThaiBaoCao.setText("Đang tổng hợp số liệu từ Render...");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachDon("Bearer " + token, null).enqueue(new Callback<List<ApiService.DonHangApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.DonHangApi>> call,
                                   @NonNull Response<List<ApiService.DonHangApi>> response) {
                if (!isAdded()) return;
                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachDon(response.body());
                    tatCaDon.clear();
                    tatCaDon.addAll(response.body());
                    taiDanhSachShipper();
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    hienLoi("Lỗi tải đơn hàng (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.DonHangApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                Log.e(TAG, "Lỗi mạng khi tải báo cáo", t);
                hienLoi("Không thể kết nối máy chủ Render!\nVui lòng kiểm tra mạng rồi bấm Thử lại.");
            }
        });
    }

    private void taiDanhSachShipper() {
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachShipper("Bearer " + token).enqueue(new Callback<List<ApiService.ShipperApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.ShipperApi>> call,
                                   @NonNull Response<List<ApiService.ShipperApi>> response) {
                if (!isAdded()) return;
                progressBarBaoCao.setVisibility(View.GONE);
                scrollBaoCao.setVisibility(View.VISIBLE);

                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachShipper(response.body());
                    tatCaShipper.clear();
                    tatCaShipper.addAll(response.body());
                    hienThiKpiVaBieuDo();
                    hienThiBangCodTheoShipper();
                    tvTrangThaiBaoCao.setText("Cập nhật theo " + tatCaDon.size() + " đơn và " + tatCaShipper.size() + " Shipper");

                    taiBaoCaoHieuSuat();
                    taiDanhSachPhieuDoiSoat();
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    hienLoi("Lỗi tải Shipper (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.ShipperApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                Log.e(TAG, "Lỗi mạng khi tải Shipper báo cáo", t);
                hienLoi("Lỗi mạng khi tải danh sách Shipper!");
            }
        });
    }

    private void taiBaoCaoHieuSuat() {
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layBaoCaoHieuSuat("Bearer " + token, null, null).enqueue(new Callback<ApiService.BaoCaoHieuSuatResponse>() {
            @Override
            public void onResponse(@NonNull Call<ApiService.BaoCaoHieuSuatResponse> call,
                                   @NonNull Response<ApiService.BaoCaoHieuSuatResponse> response) {
                if (!isAdded()) return;
                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuBaoCaoHieuSuat(response.body());
                    hienThiHieuSuat(response.body());
                } else {
                    tvHieuSuatTong.setText("Chưa tải được báo cáo hiệu suất (Mã: " + response.code() + ")");
                }
            }

            @Override
            public void onFailure(@NonNull Call<ApiService.BaoCaoHieuSuatResponse> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                tvHieuSuatTong.setText("Không tải được báo cáo hiệu suất.");
            }
        });
    }

    private void hienThiHieuSuat(ApiService.BaoCaoHieuSuatResponse data) {
        Context ctx = requireContext();
        if (data.tu != null && data.den != null) {
            tvTieuDeHieuSuat.setText("Hiệu suất (" + data.tu + " → " + data.den + ")");
        }
        ApiService.TongHieuSuat t = data.tong;
        if (t != null) {
            String tyLeStr = (t.ty_le_thanh_cong != null) ? (t.ty_le_thanh_cong + "%") : "–";
            String tgStr = (t.thoi_gian_tb_phut != null) ? (t.thoi_gian_tb_phut + " phút") : "–";
            tvHieuSuatTong.setText("Tổng: " + t.tong_don + " đơn  •  Thành công: " + tyLeStr
                    + "\nGiao TB: " + tgStr + "  •  Trễ hẹn: " + t.tre_hen + " đơn"
                    + "\nCOD thành công: " + DieuPhoiUtil.dinhDangTien(Math.round(t.cod_thanh_cong)));
        }

        layoutHieuSuatKhuVuc.removeAllViews();
        if (data.theoKhuVuc == null) return;
        for (ApiService.KhuVucHieuSuat kv : data.theoKhuVuc) {
            if (kv.tong_don == 0) continue;
            TextView tv = new TextView(ctx);
            String tyLeKv = (kv.ty_le_thanh_cong != null) ? (kv.ty_le_thanh_cong + "%") : "–";
            tv.setText("• " + kv.ten_khu_vuc + " (" + kv.phuong_xa + "): "
                    + kv.thanh_cong + "/" + kv.tong_don + " đơn (" + tyLeKv + ") • Trễ: " + kv.tre_hen);
            tv.setTextColor(Color.parseColor("#18181B"));
            tv.setTextSize(13f);
            tv.setPadding(0, dp(3), 0, dp(3));
            layoutHieuSuatKhuVuc.addView(tv);
        }
    }

    private void taiDanhSachPhieuDoiSoat() {
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachDoiSoat("Bearer " + token, null, null, null).enqueue(new Callback<List<ApiService.PhieuDoiSoatApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.PhieuDoiSoatApi>> call,
                                   @NonNull Response<List<ApiService.PhieuDoiSoatApi>> response) {
                if (!isAdded()) return;
                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachDoiSoat(response.body());
                    hienThiDanhSachPhieuDoiSoat(response.body());
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.PhieuDoiSoatApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                Log.e(TAG, "Lỗi tải phiếu đối soát", t);
            }
        });
    }

    private void hienThiDanhSachPhieuDoiSoat(List<ApiService.PhieuDoiSoatApi> ds) {
        layoutPhieuDoiSoat.removeAllViews();
        if (ds.isEmpty()) {
            TextView tv = new TextView(requireContext());
            tv.setText("Chưa có phiếu đối soát COD nào. Bấm Lập phiếu để tạo.");
            tv.setTextColor(Color.parseColor("#71717A"));
            tv.setTextSize(13.5f);
            layoutPhieuDoiSoat.addView(tv);
            return;
        }

        int gioiHan = Math.min(ds.size(), 15);
        for (int i = 0; i < gioiHan; i++) {
            themThePhieuDoiSoat(ds.get(i));
        }
    }

    private void themThePhieuDoiSoat(ApiService.PhieuDoiSoatApi p) {
        Context ctx = requireContext();
        MaterialCardView card = new MaterialCardView(ctx);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        params.bottomMargin = dp(8);
        card.setLayoutParams(params);
        card.setRadius(dp(14));
        card.setCardElevation(0);
        card.setStrokeWidth(dp(1));
        card.setStrokeColor(Color.parseColor("#F0EBE1"));
        card.setCardBackgroundColor(Color.parseColor("#FFFDF9"));

        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(14), dp(12), dp(14), dp(12));

        LinearLayout hang1 = new LinearLayout(ctx);
        hang1.setOrientation(LinearLayout.HORIZONTAL);

        TextView tvTen = new TextView(ctx);
        tvTen.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        tvTen.setText((p.ten_shipper != null ? p.ten_shipper : "Shipper #" + p.shipper_id) + " • " + p.ngay);
        tvTen.setTextColor(Color.parseColor("#18181B"));
        tvTen.setTextSize(14.5f);
        tvTen.setTypeface(null, Typeface.BOLD);
        hang1.addView(tvTen);

        TextView tvBadge = new TextView(ctx);
        tvBadge.setPadding(dp(8), dp(2), dp(8), dp(2));
        tvBadge.setTextSize(11.5f);
        tvBadge.setTypeface(null, Typeface.BOLD);
        if ("DA_KHOP".equals(p.trang_thai)) {
            tvBadge.setText("Đã khớp");
            tvBadge.setTextColor(Color.parseColor("#15803D"));
            tvBadge.setBackgroundColor(Color.parseColor("#DCFCE7"));
        } else if ("CO_CHENH_LECH".equals(p.trang_thai)) {
            tvBadge.setText("Có chênh lệch");
            tvBadge.setTextColor(Color.parseColor("#B91C1C"));
            tvBadge.setBackgroundColor(Color.parseColor("#FEE2E2"));
        } else {
            tvBadge.setText("Chờ đối soát");
            tvBadge.setTextColor(Color.parseColor("#B45309"));
            tvBadge.setBackgroundColor(Color.parseColor("#FEF3C7"));
        }
        hang1.addView(tvBadge);
        box.addView(hang1);

        long tongCod = Math.round(docSoThuc(p.tong_cod));
        long daNop = Math.round(docSoThuc(p.da_nop));
        long chenhLech = Math.round(docSoThuc(p.chenh_lech));

        TextView tvTien = new TextView(ctx);
        tvTien.setText("Phải thu: " + DieuPhoiUtil.dinhDangTien(tongCod)
                + "  |  Đã nộp: " + DieuPhoiUtil.dinhDangTien(daNop)
                + "\nChênh lệch: " + DieuPhoiUtil.dinhDangTien(chenhLech));
        tvTien.setTextColor(Color.parseColor("#52525B"));
        tvTien.setTextSize(13f);
        tvTien.setPadding(0, dp(6), 0, dp(6));
        box.addView(tvTien);

        if ("CHO_DOI_SOAT".equals(p.trang_thai)) {
            MaterialButton btnXacNhan = new MaterialButton(ctx);
            btnXacNhan.setText("Xác nhận đã thu COD");
            btnXacNhan.setBackgroundColor(Color.parseColor("#F97316"));
            btnXacNhan.setTextColor(Color.WHITE);
            btnXacNhan.setTextSize(14f);
            btnXacNhan.setTypeface(null, Typeface.BOLD);
            LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, dp(42));
            lpBtn.topMargin = dp(4);
            btnXacNhan.setLayoutParams(lpBtn);
            btnXacNhan.setOnClickListener(v -> moDialogXacNhanDoiSoat(p, tongCod));
            box.addView(btnXacNhan);
        }

        card.addView(box);
        layoutPhieuDoiSoat.addView(card);
    }

    private void moDialogLapPhieuDoiSoat() {
        Context ctx = requireContext();
        if (tatCaShipper.isEmpty()) {
            Toast.makeText(ctx, "Chưa có danh sách Shipper!", Toast.LENGTH_SHORT).show();
            return;
        }

        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setBackgroundColor(Color.parseColor("#FFFDF9"));
        box.setPadding(52, 40, 52, 16);

        TextView tvTitle = new TextView(ctx);
        tvTitle.setText("Lập phiếu đối soát COD");
        tvTitle.setTextColor(Color.parseColor("#18181B"));
        tvTitle.setTextSize(18f);
        tvTitle.setTypeface(null, Typeface.BOLD);
        tvTitle.setPadding(0, 0, 0, 20);
        box.addView(tvTitle);

        List<String> tenShippers = new ArrayList<>();
        for (ApiService.ShipperApi s : tatCaShipper) {
            tenShippers.add("#" + s.id + " - " + s.ho_ten);
        }
        Spinner spShipper = new Spinner(ctx);
        ArrayAdapter<String> spAdapter = new ArrayAdapter<String>(
                ctx, android.R.layout.simple_spinner_item, tenShippers) {
            @NonNull @Override
            public View getView(int p, @Nullable View v, @NonNull ViewGroup g) {
                TextView tv = (TextView) super.getView(p, v, g);
                tv.setTextColor(Color.parseColor("#18181B"));
                return tv;
            }
            @NonNull @Override
            public View getDropDownView(int p, @Nullable View v, @NonNull ViewGroup g) {
                TextView tv = (TextView) super.getDropDownView(p, v, g);
                tv.setTextColor(Color.parseColor("#18181B"));
                tv.setBackgroundColor(Color.parseColor("#FFFDF9"));
                tv.setPadding(24, 20, 24, 20);
                return tv;
            }
        };
        spAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spShipper.setAdapter(spAdapter);
        spShipper.setBackgroundColor(Color.parseColor("#FAF7F2"));
        spShipper.setPadding(16, 16, 16, 16);
        box.addView(spShipper);

        Calendar cal = Calendar.getInstance(TimeZone.getTimeZone("GMT+7"));
        final String[] ngayChon = {String.format(Locale.US, "%04d-%02d-%02d",
                cal.get(Calendar.YEAR), cal.get(Calendar.MONTH) + 1, cal.get(Calendar.DAY_OF_MONTH))};

        MaterialButton btnNgay = new MaterialButton(ctx);
        btnNgay.setText("Ngày: " + ngayChon[0]);
        btnNgay.setIconResource(R.drawable.ic_calendar_24);
        btnNgay.setIconTint(android.content.res.ColorStateList.valueOf(Color.parseColor("#52525B")));
        btnNgay.setBackgroundColor(Color.parseColor("#FAF7F2"));
        btnNgay.setTextColor(Color.parseColor("#18181B"));
        btnNgay.setTextSize(14f);
        LinearLayout.LayoutParams lpNgay = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lpNgay.topMargin = 20;
        btnNgay.setLayoutParams(lpNgay);
        btnNgay.setOnClickListener(v -> new DatePickerDialog(ctx, (view, y, m, d) -> {
            ngayChon[0] = String.format(Locale.US, "%04d-%02d-%02d", y, m + 1, d);
            btnNgay.setText("Ngày: " + ngayChon[0]);
        }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show());
        box.addView(btnNgay);

        AlertDialog dialog = new AlertDialog.Builder(ctx)
                .setView(box)
                .setPositiveButton("Lập phiếu", (d, w) -> {
                    int pos = spShipper.getSelectedItemPosition();
                    goiApiLapPhieuDoiSoat(tatCaShipper.get(pos).id, ngayChon[0]);
                })
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(new ColorDrawable(Color.parseColor("#FFFDF9")));
            }
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setTextColor(Color.parseColor("#C2410C"));
            dialog.getButton(AlertDialog.BUTTON_NEGATIVE).setTextColor(Color.parseColor("#52525B"));
        });
        dialog.show();
    }

    private void goiApiLapPhieuDoiSoat(int shipperId, String ngay) {
        ApiClient.getClient().create(ApiService.class)
                .lapPhieuDoiSoat("Bearer " + token, new ApiService.LapPhieuDoiSoatRequest(shipperId, ngay))
                .enqueue(new Callback<ApiService.PhieuDoiSoatApi>() {
                    @Override
                    public void onResponse(@NonNull Call<ApiService.PhieuDoiSoatApi> call,
                                           @NonNull Response<ApiService.PhieuDoiSoatApi> response) {
                        if (!isAdded()) return;
                        if (response.isSuccessful() && response.body() != null) {
                            Toast.makeText(requireContext(),
                                    "Đã lập phiếu đối soát ngày " + response.body().ngay, Toast.LENGTH_SHORT).show();
                            taiDanhSachPhieuDoiSoat();
                        } else if (response.code() == 401) {
                            xuLyHetPhien();
                        } else {
                            Toast.makeText(requireContext(), docThongBaoLoi(response), Toast.LENGTH_LONG).show();
                        }
                    }

                    @Override
                    public void onFailure(@NonNull Call<ApiService.PhieuDoiSoatApi> call, @NonNull Throwable t) {
                        if (!isAdded()) return;
                        Toast.makeText(requireContext(), "Lỗi mạng khi lập phiếu!", Toast.LENGTH_SHORT).show();
                    }
                });
    }

    private void moDialogXacNhanDoiSoat(ApiService.PhieuDoiSoatApi p, long tongCod) {
        Context ctx = requireContext();
        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setBackgroundColor(Color.parseColor("#FFFDF9"));
        box.setPadding(52, 40, 52, 16);

        TextView tvTitle = new TextView(ctx);
        tvTitle.setText("Xác nhận đối soát COD");
        tvTitle.setTextColor(Color.parseColor("#18181B"));
        tvTitle.setTextSize(18f);
        tvTitle.setTypeface(null, Typeface.BOLD);
        tvTitle.setPadding(0, 0, 0, 12);
        box.addView(tvTitle);

        TextView tvInfo = new TextView(ctx);
        tvInfo.setText("Shipper: " + p.ten_shipper + " (" + p.ngay + ")\n"
                + "COD phải nộp: " + DieuPhoiUtil.dinhDangTien(tongCod));
        tvInfo.setTextColor(Color.parseColor("#52525B"));
        tvInfo.setTextSize(14f);
        tvInfo.setPadding(0, 0, 0, 16);
        box.addView(tvInfo);

        EditText edtDaNop = new EditText(ctx);
        edtDaNop.setInputType(InputType.TYPE_CLASS_NUMBER);
        edtDaNop.setHint("Nhập số tiền thực nộp (đ)");
        edtDaNop.setText(String.valueOf(tongCod));
        edtDaNop.setTextColor(Color.parseColor("#18181B"));
        edtDaNop.setHintTextColor(Color.parseColor("#A1A1AA"));
        edtDaNop.setBackgroundColor(Color.parseColor("#FAF7F2"));
        edtDaNop.setPadding(24, 24, 24, 24);
        box.addView(edtDaNop);

        AlertDialog dialog = new AlertDialog.Builder(ctx)
                .setView(box)
                .setPositiveButton("Chốt đối soát", (d, w) -> {
                    String str = edtDaNop.getText().toString().trim();
                    double daNop;
                    try {
                        daNop = Double.parseDouble(str);
                        if (daNop < 0) throw new IllegalArgumentException();
                    } catch (Exception e) {
                        Toast.makeText(ctx, "Số tiền đã nộp phải >= 0!", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    goiApiXacNhanDoiSoat(p.id, daNop);
                })
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(new ColorDrawable(Color.parseColor("#FFFDF9")));
            }
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).setTextColor(Color.parseColor("#C2410C"));
            dialog.getButton(AlertDialog.BUTTON_NEGATIVE).setTextColor(Color.parseColor("#52525B"));
        });
        dialog.show();
    }

    private void goiApiXacNhanDoiSoat(int phieuId, double daNop) {
        ApiClient.getClient().create(ApiService.class)
                .xacNhanDoiSoat("Bearer " + token, phieuId, new ApiService.XacNhanDoiSoatRequest(daNop))
                .enqueue(new Callback<ApiService.PhieuDoiSoatApi>() {
                    @Override
                    public void onResponse(@NonNull Call<ApiService.PhieuDoiSoatApi> call,
                                           @NonNull Response<ApiService.PhieuDoiSoatApi> response) {
                        if (!isAdded()) return;
                        if (response.isSuccessful() && response.body() != null) {
                            String kq = "DA_KHOP".equals(response.body().trang_thai) ? "Đã khớp đủ!" : "Đã chốt (có chênh lệch)";
                            Toast.makeText(requireContext(), kq, Toast.LENGTH_LONG).show();
                            taiDanhSachPhieuDoiSoat();
                        } else if (response.code() == 401) {
                            xuLyHetPhien();
                        } else {
                            Toast.makeText(requireContext(), docThongBaoLoi(response), Toast.LENGTH_LONG).show();
                        }
                    }

                    @Override
                    public void onFailure(@NonNull Call<ApiService.PhieuDoiSoatApi> call, @NonNull Throwable t) {
                        if (!isAdded()) return;
                        Toast.makeText(requireContext(), "Lỗi mạng khi xác nhận đối soát!", Toast.LENGTH_SHORT).show();
                    }
                });
    }

    private void hienThiKpiVaBieuDo() {
        int chuaGan = 0, daGan = 0, dangGiao = 0, thanhCong = 0, thatBai = 0, daHuy = 0;
        long tongCodDaThu = 0;

        for (ApiService.DonHangApi don : tatCaDon) {
            String tt = don.trang_thai != null ? don.trang_thai : "CHUA_GAN";
            long cod = Math.round(docSoThuc(don.tien_cod));

            if ("CHUA_GAN".equals(tt) || "CHO_GIAO_LAI".equals(tt)) chuaGan++;
            else if ("DA_GAN".equals(tt)) daGan++;
            else if ("DA_LAY_HANG".equals(tt) || "DANG_GIAO".equals(tt)) dangGiao++;
            else if ("THANH_CONG".equals(tt)) { thanhCong++; tongCodDaThu += cod; }
            else if ("THAT_BAI".equals(tt) || "DA_HOAN_TRA".equals(tt)) thatBai++;
            else if ("DA_HUY".equals(tt)) daHuy++;
        }

        tvKpiTongDon.setText(String.valueOf(tatCaDon.size()));
        int tongKetThuc = thanhCong + thatBai;
        int tyLe = tongKetThuc > 0 ? Math.round((thanhCong * 100f) / tongKetThuc) : 0;
        tvKpiTyLe.setText(tyLe + "%");
        tvKpiTongCod.setText(DieuPhoiUtil.dinhDangTien(tongCodDaThu));

        List<PieEntry> entries = new ArrayList<>();
        List<Integer> colors = new ArrayList<>();
        if (chuaGan > 0) { entries.add(new PieEntry(chuaGan, "Chờ gán (" + chuaGan + ")")); colors.add(Color.parseColor("#F97316")); }
        if (daGan > 0) { entries.add(new PieEntry(daGan, "Đã gán (" + daGan + ")")); colors.add(Color.parseColor("#3B82F6")); }
        if (dangGiao > 0) { entries.add(new PieEntry(dangGiao, "Đang giao (" + dangGiao + ")")); colors.add(Color.parseColor("#EAB308")); }
        if (thanhCong > 0) { entries.add(new PieEntry(thanhCong, "Thành công (" + thanhCong + ")")); colors.add(Color.parseColor("#16A34A")); }
        if (thatBai > 0) { entries.add(new PieEntry(thatBai, "Thất bại (" + thatBai + ")")); colors.add(Color.parseColor("#DC2626")); }
        if (daHuy > 0) { entries.add(new PieEntry(daHuy, "Đã hủy (" + daHuy + ")")); colors.add(Color.parseColor("#71717A")); }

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
        pieChartDonHang.setDrawEntryLabels(false);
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

    private void hienThiBangCodTheoShipper() {
        Context ctx = requireContext();
        layoutDanhSachCod.removeAllViews();
        for (ApiService.ShipperApi shipper : tatCaShipper) {
            int soDonDangGiao = 0, soDonThanhCong = 0;
            long codPhaiNop = 0, codDangGiao = 0;

            for (ApiService.DonHangApi don : tatCaDon) {
                boolean khopId = don.shipper_id != null && don.shipper_id == shipper.id;
                boolean khopTen = shipper.ho_ten != null && shipper.ho_ten.equals(don.ten_shipper);
                if (!khopId && !khopTen) continue;

                long cod = Math.round(docSoThuc(don.tien_cod));
                String tt = don.trang_thai != null ? don.trang_thai : "";
                if ("THANH_CONG".equals(tt)) {
                    soDonThanhCong++;
                    codPhaiNop += cod;
                } else if ("DA_GAN".equals(tt) || "DA_LAY_HANG".equals(tt) || "DANG_GIAO".equals(tt)) {
                    soDonDangGiao++;
                    codDangGiao += cod;
                }
            }

            MaterialCardView card = new MaterialCardView(ctx);
            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            params.bottomMargin = dp(8);
            card.setLayoutParams(params);
            card.setRadius(dp(14));
            card.setCardElevation(0);
            card.setStrokeWidth(dp(1));
            card.setStrokeColor(Color.parseColor("#F0EBE1"));
            card.setCardBackgroundColor(Color.parseColor("#FFFDF9"));

            LinearLayout box = new LinearLayout(ctx);
            box.setOrientation(LinearLayout.VERTICAL);
            box.setPadding(dp(14), dp(12), dp(14), dp(12));

            TextView tvTen = new TextView(ctx);
            tvTen.setText(shipper.ho_ten + "  (" + shipper.bien_so + ")");
            tvTen.setTextColor(Color.parseColor("#18181B"));
            tvTen.setTextSize(14.5f);
            tvTen.setTypeface(null, Typeface.BOLD);
            box.addView(tvTen);

            TextView tvDon = new TextView(ctx);
            tvDon.setText("Đang giao: " + soDonDangGiao + " đơn · Giao thành công: " + soDonThanhCong + " đơn");
            tvDon.setTextColor(Color.parseColor("#71717A"));
            tvDon.setTextSize(13f);
            tvDon.setPadding(0, dp(4), 0, dp(4));
            box.addView(tvDon);

            TextView tvTien = new TextView(ctx);
            tvTien.setText("COD phải nộp: " + DieuPhoiUtil.dinhDangTien(codPhaiNop)
                    + "   |   Đang giao: " + DieuPhoiUtil.dinhDangTien(codDangGiao));
            tvTien.setTextColor(Color.parseColor("#C2410C"));
            tvTien.setTextSize(13.5f);
            tvTien.setTypeface(null, Typeface.BOLD);
            box.addView(tvTien);

            card.addView(box);
            layoutDanhSachCod.addView(card);
        }
    }

    private double docSoThuc(String chuoi) {
        try {
            if (chuoi != null) return Double.parseDouble(chuoi);
        } catch (Exception ignored) {}
        return 0;
    }

    private String docThongBaoLoi(Response<?> response) {
        try {
            if (response.errorBody() != null) {
                JSONObject json = new JSONObject(response.errorBody().string());
                if (json.has("loi")) return json.getString("loi");
            }
        } catch (Exception ignored) {}
        return "Lỗi mã: " + response.code();
    }

    private int dp(int giaTri) {
        return Math.round(giaTri * getResources().getDisplayMetrics().density);
    }

    private void hienLoi(String thongBao) {
        progressBarBaoCao.setVisibility(View.GONE);
        scrollBaoCao.setVisibility(View.GONE);
        layoutLoiBaoCao.setVisibility(View.VISIBLE);
        tvLoiBaoCao.setText(thongBao);
        tvTrangThaiBaoCao.setText("Không tải được dữ liệu");
    }

    private void xuLyHetPhien() {
        AppDataCache.xoaTatCa();
        requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE).edit().clear().apply();
        Intent intent = new Intent(requireContext(), LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        requireActivity().finish();
    }
}
