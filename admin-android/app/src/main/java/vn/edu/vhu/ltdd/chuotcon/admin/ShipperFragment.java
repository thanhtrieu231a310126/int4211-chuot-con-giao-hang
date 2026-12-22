package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.chip.ChipGroup;
import com.google.android.material.textfield.TextInputEditText;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class ShipperFragment extends Fragment {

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
    private boolean laQuanLy = false;
    private String trangThaiDangChon = "TAT_CA";
    private String tuKhoaTimKiem = "";

    @Nullable
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container,
                             @Nullable Bundle savedInstanceState) {
        return inflater.inflate(R.layout.fragment_shipper, container, false);
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);

        EdgeToEdgeUtil.apDungTopInset(view.findViewById(R.id.headerShipper));

        tvThongKeShipper = view.findViewById(R.id.tvThongKeShipper);
        tvTrongShipper = view.findViewById(R.id.tvTrongShipper);
        tvThongBaoLoiShipper = view.findViewById(R.id.tvThongBaoLoiShipper);
        edtTimShipper = view.findViewById(R.id.edtTimShipper);
        chipGroupTrangThaiShipper = view.findViewById(R.id.chipGroupTrangThaiShipper);
        progressBarShipper = view.findViewById(R.id.progressBarShipper);
        layoutLoiShipper = view.findViewById(R.id.layoutLoiShipper);
        rvShipper = view.findViewById(R.id.rvShipper);

        view.findViewById(R.id.btnLamMoiShipper).setOnClickListener(v -> taiDanhSachShipper());
        view.findViewById(R.id.btnThuLaiShipper).setOnClickListener(v -> taiDanhSachShipper());
        SharedPreferences pref = requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE);
        token = pref.getString("TOKEN", null);
        laQuanLy = "QUAN_LY".equals(pref.getString("VAI_TRO", "DIEU_PHOI"));

        View btnThemShipper = view.findViewById(R.id.btnThemShipper);
        if (laQuanLy) {
            btnThemShipper.setVisibility(View.VISIBLE);
            btnThemShipper.setOnClickListener(v ->
                    startActivity(new Intent(requireContext(), TaoSuaShipperActivity.class)));
        } else {
            btnThemShipper.setVisibility(View.GONE);
        }

        rvShipper.setLayoutManager(new LinearLayoutManager(requireContext()));
        adapter = new ShipperAdapter(danhSachHienThi, this::taiVaHienChiTietShipper);
        rvShipper.setAdapter(adapter);

        chipGroupTrangThaiShipper.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (checkedIds.isEmpty()) return;
            int id = checkedIds.get(0);
            if (id == R.id.chipShipperRanh) trangThaiDangChon = "RANH";
            else if (id == R.id.chipShipperBan) trangThaiDangChon = "BAN";
            else if (id == R.id.chipShipperNghi) trangThaiDangChon = "NGHI";
            else trangThaiDangChon = "TAT_CA";
            locDanhSachShipper();
        });

        edtTimShipper.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void afterTextChanged(Editable s) {}
            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                tuKhoaTimKiem = s != null ? s.toString().trim().toLowerCase(Locale.ROOT) : "";
                locDanhSachShipper();
            }
        });
    }

    @Override
    public void onResume() {
        super.onResume();
        if (token != null && !token.isEmpty()) {
            if (!AppDataCache.canTaiLaiShipper && !AppDataCache.danhSachShipper.isEmpty()) {
                progressBarShipper.setVisibility(View.GONE);
                layoutLoiShipper.setVisibility(View.GONE);
                tatCaShipper.clear();
                tatCaShipper.addAll(AppDataCache.danhSachShipper);
                capNhatThongKeHeader();
                locDanhSachShipper();
            } else {
                taiDanhSachShipper();
            }
        }
    }

    private void taiDanhSachShipper() {
        progressBarShipper.setVisibility(View.VISIBLE);
        layoutLoiShipper.setVisibility(View.GONE);
        tvTrongShipper.setVisibility(View.GONE);
        rvShipper.setVisibility(View.GONE);
        tvThongKeShipper.setText("Đang tải danh sách từ Render...");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachShipper("Bearer " + token).enqueue(new Callback<List<ApiService.ShipperApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.ShipperApi>> call,
                                   @NonNull Response<List<ApiService.ShipperApi>> response) {
                if (!isAdded()) return;
                progressBarShipper.setVisibility(View.GONE);
                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachShipper(response.body());
                    tatCaShipper.clear();
                    tatCaShipper.addAll(response.body());
                    capNhatThongKeHeader();
                    locDanhSachShipper();
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    hienThiLoiMang("Máy chủ trả về lỗi (Mã: " + response.code() + "). Vui lòng thử lại.");
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.ShipperApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                progressBarShipper.setVisibility(View.GONE);
                Log.e(TAG, "Lỗi kết nối khi tải shipper", t);
                hienThiLoiMang("Mất kết nối hoặc máy chủ Render đang khởi động.\nVui lòng kiểm tra mạng rồi bấm Thử lại.");
            }
        });
    }

    private void capNhatThongKeHeader() {
        int ranh = 0, ban = 0, nghi = 0;
        for (ApiService.ShipperApi s : tatCaShipper) {
            if ("NGHI".equals(s.trang_thai)) nghi++;
            else if ("BAN".equals(s.trang_thai)) ban++;
            else ranh++;
        }
        tvThongKeShipper.setText(tatCaShipper.size() + " shipper • " + ranh + " rảnh • " + ban + " bận • " + nghi + " nghỉ");
    }

    private void locDanhSachShipper() {
        danhSachHienThi.clear();
        for (ApiService.ShipperApi s : tatCaShipper) {
            boolean khopTrangThai = "TAT_CA".equals(trangThaiDangChon) || trangThaiDangChon.equals(s.trang_thai);
            boolean khopTuKhoa = true;
            if (!tuKhoaTimKiem.isEmpty()) {
                String ten = s.ho_ten != null ? s.ho_ten.toLowerCase(Locale.ROOT) : "";
                String sdt = s.sdt != null ? s.sdt.toLowerCase(Locale.ROOT) : "";
                String bienSo = s.bien_so != null ? s.bien_so.toLowerCase(Locale.ROOT) : "";
                khopTuKhoa = ten.contains(tuKhoaTimKiem) || sdt.contains(tuKhoaTimKiem) || bienSo.contains(tuKhoaTimKiem);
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

    private void taiVaHienChiTietShipper(ApiService.ShipperApi s) {
        Toast.makeText(requireContext(), "Đang tải hồ sơ " + s.ho_ten + "...", Toast.LENGTH_SHORT).show();
        ApiService api = ApiClient.getClient().create(ApiService.class);
        api.layChiTietShipper("Bearer " + token, s.id).enqueue(new Callback<ApiService.ShipperChiTietApi>() {
            @Override
            public void onResponse(@NonNull Call<ApiService.ShipperChiTietApi> call,
                                   @NonNull Response<ApiService.ShipperChiTietApi> response) {
                if (!isAdded()) return;
                if (response.isSuccessful() && response.body() != null) {
                    hienDialogHoSoShipper(response.body());
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    Toast.makeText(requireContext(), "Không tải được chi tiết shipper", Toast.LENGTH_SHORT).show();
                }
            }

            @Override
            public void onFailure(@NonNull Call<ApiService.ShipperChiTietApi> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                Toast.makeText(requireContext(), "Lỗi mạng khi tải hồ sơ!", Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void hienDialogHoSoShipper(ApiService.ShipperChiTietApi s) {
        Context ctx = requireContext();
        View dialogView = LayoutInflater.from(ctx).inflate(R.layout.dialog_ho_so_shipper, null);

        TextView tvMaId = dialogView.findViewById(R.id.tvHoSoMaId);
        MaterialCardView cardTrangThai = dialogView.findViewById(R.id.cardHoSoTrangThai);
        TextView tvTrangThai = dialogView.findViewById(R.id.tvHoSoTrangThai);
        TextView tvTen = dialogView.findViewById(R.id.tvHoSoTen);
        TextView tvEmail = dialogView.findViewById(R.id.tvHoSoEmail);
        TextView tvSdt = dialogView.findViewById(R.id.tvHoSoSdt);
        TextView tvBienSo = dialogView.findViewById(R.id.tvHoSoBienSo);
        TextView tvKhuVuc = dialogView.findViewById(R.id.tvHoSoKhuVuc);
        TextView tvTaiTrong = dialogView.findViewById(R.id.tvHoSoTaiTrong);
        TextView tvGiayTo = dialogView.findViewById(R.id.tvHoSoGiayTo);
        MaterialButton btnGoi = dialogView.findViewById(R.id.btnHoSoGoiShipper);

        tvMaId.setText("Mã shipper: #" + s.id);
        TrangThaiUiUtil.apDungBadgeShipper(ctx, cardTrangThai, tvTrangThai, s.trang_thai);
        tvTen.setText(s.ho_ten != null ? s.ho_ten : "Chưa rõ");

        if (s.email != null) {
            tvEmail.setVisibility(View.VISIBLE);
            tvEmail.setText("Email: " + s.email);
        } else {
            tvEmail.setVisibility(View.GONE);
        }

        tvSdt.setText("SĐT: " + (s.sdt != null ? s.sdt : "Chưa có"));
        tvBienSo.setText("Biển số: " + (s.bien_so != null ? s.bien_so : "Chưa có"));

        String khuVuc = (s.ten_khu_vuc != null ? s.ten_khu_vuc : "")
                + (s.phuong_xa != null ? " - " + s.phuong_xa : "");
        if (!khuVuc.trim().isEmpty()) {
            tvKhuVuc.setVisibility(View.VISIBLE);
            tvKhuVuc.setText("Khu vực: " + khuVuc);
        } else {
            tvKhuVuc.setVisibility(View.GONE);
        }

        if (s.so_don_toi_da > 0 && s.so_don_dang_cam >= s.so_don_toi_da) {
            tvTaiTrong.setText("Đang cầm: " + s.so_don_dang_cam + " / " + s.so_don_toi_da + " đơn (Đầy tải)");
            tvTaiTrong.setTextColor(ContextCompat.getColor(ctx, R.color.brand_orange));
        } else {
            tvTaiTrong.setText("Đang cầm: " + s.so_don_dang_cam + " / " + s.so_don_toi_da + " đơn");
            tvTaiTrong.setTextColor(ContextCompat.getColor(ctx, R.color.info_blue));
        }

        StringBuilder sbGiayTo = new StringBuilder();
        if (s.giayTo == null || s.giayTo.isEmpty()) {
            sbGiayTo.append("• Chưa có giấy tờ nào");
        } else {
            for (ApiService.GiayToShipperApi gt : s.giayTo) {
                sbGiayTo.append("• ").append(gt.loai).append(": ").append(gt.so_giay_to);
                if (gt.ngay_het_han != null && !gt.ngay_het_han.isEmpty()) {
                    sbGiayTo.append(" (HSD: ").append(gt.ngay_het_han).append(")");
                }
                sbGiayTo.append("\n");
            }
        }
        tvGiayTo.setText(sbGiayTo.toString().trim());

        if (s.sdt != null && !s.sdt.trim().isEmpty()) {
            btnGoi.setVisibility(View.VISIBLE);
            btnGoi.setText("Gọi shipper (" + s.sdt.trim() + ")");
            btnGoi.setOnClickListener(v ->
                    startActivity(new Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + s.sdt.trim()))));
        } else {
            btnGoi.setVisibility(View.GONE);
        }

        AlertDialog.Builder builder = new AlertDialog.Builder(ctx)
                .setView(dialogView)
                .setNegativeButton("Đóng", null);

        if (laQuanLy) {
            builder.setPositiveButton("Sửa / Đổi TT", (d, w) -> {
                Intent i = new Intent(ctx, TaoSuaShipperActivity.class);
                i.putExtra("SHIPPER_ID", s.id);
                i.putExtra("HO_TEN", s.ho_ten);
                i.putExtra("SDT", s.sdt);
                i.putExtra("BIEN_SO", s.bien_so);
                i.putExtra("KHU_VUC_ID", s.khu_vuc_phu_trach != null ? s.khu_vuc_phu_trach : -1);
                i.putExtra("SO_DON_TOI_DA", s.so_don_toi_da);
                i.putExtra("TRANG_THAI", s.trang_thai);
                startActivity(i);
            });
            builder.setNeutralButton("+ Giấy tờ", (d, w) -> hienDialogThemGiayTo(s));
        }

        AlertDialog dialog = builder.create();
        dialog.setOnShowListener(d -> {
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(
                        ContextCompat.getDrawable(ctx, R.drawable.bg_dialog_surface));
            }
            if (dialog.getButton(AlertDialog.BUTTON_POSITIVE) != null) {
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setTextColor(
                        ContextCompat.getColor(ctx, R.color.brand_primary));
            }
            if (dialog.getButton(AlertDialog.BUTTON_NEUTRAL) != null) {
                dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setTextColor(
                        ContextCompat.getColor(ctx, R.color.info_blue));
            }
            if (dialog.getButton(AlertDialog.BUTTON_NEGATIVE) != null) {
                dialog.getButton(AlertDialog.BUTTON_NEGATIVE).setTextColor(
                        ContextCompat.getColor(ctx, R.color.text_secondary));
            }
        });
        dialog.show();
    }

    private void hienDialogThemGiayTo(ApiService.ShipperChiTietApi s) {
        Context ctx = requireContext();
        View dialogView = LayoutInflater.from(ctx).inflate(R.layout.dialog_them_giay_to, null);

        TextView tvTitle = dialogView.findViewById(R.id.tvTieuDeThemGiayTo);
        Spinner spLoai = dialogView.findViewById(R.id.spLoaiGiayToDialog);
        TextInputEditText edtSo = dialogView.findViewById(R.id.edtSoGiayToDialog);
        TextInputEditText edtHan = dialogView.findViewById(R.id.edtHanGiayToDialog);

        tvTitle.setText("Thêm giấy tờ • " + s.ho_ten);

        List<String> loaiList = Arrays.asList("CCCD", "GPLX", "DANG_KY_XE");
        ArrayAdapter<String> loaiAdapter = new ArrayAdapter<String>(
                ctx, android.R.layout.simple_spinner_item, loaiList) {
            @NonNull @Override
            public View getView(int p, @Nullable View v, @NonNull ViewGroup g) {
                TextView tv = (TextView) super.getView(p, v, g);
                tv.setTextColor(ContextCompat.getColor(ctx, R.color.text_primary));
                tv.setTextSize(14f);
                return tv;
            }
            @NonNull @Override
            public View getDropDownView(int p, @Nullable View v, @NonNull ViewGroup g) {
                TextView tv = (TextView) super.getDropDownView(p, v, g);
                tv.setTextColor(ContextCompat.getColor(ctx, R.color.text_primary));
                tv.setBackgroundColor(ContextCompat.getColor(ctx, R.color.bg_surface));
                int pad = Math.round(12 * ctx.getResources().getDisplayMetrics().density);
                tv.setPadding(pad, pad, pad, pad);
                return tv;
            }
        };
        loaiAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spLoai.setAdapter(loaiAdapter);

        AlertDialog dialog = new AlertDialog.Builder(ctx)
                .setView(dialogView)
                .setPositiveButton("Lưu giấy tờ", (d, w) -> {
                    String so = edtSo.getText() != null ? edtSo.getText().toString().trim() : "";
                    String han = edtHan.getText() != null ? edtHan.getText().toString().trim() : "";
                    if (so.isEmpty()) {
                        Toast.makeText(ctx, "Vui lòng nhập số giấy tờ!", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    if (!han.isEmpty() && !han.matches("^\\d{4}-\\d{2}-\\d{2}$")) {
                        Toast.makeText(ctx, "Ngày hết hạn phải dạng YYYY-MM-DD (vd: 2030-05-01)", Toast.LENGTH_LONG).show();
                        return;
                    }
                    ApiService.ThemGiayToRequest req = new ApiService.ThemGiayToRequest();
                    req.loai = (String) spLoai.getSelectedItem();
                    req.soGiayTo = so;
                    req.ngayHetHan = han.isEmpty() ? null : han;

                    ApiClient.getClient().create(ApiService.class)
                            .themGiayTo("Bearer " + token, s.id, req)
                            .enqueue(new Callback<ApiService.GiayToShipperApi>() {
                                @Override
                                public void onResponse(@NonNull Call<ApiService.GiayToShipperApi> c,
                                                       @NonNull Response<ApiService.GiayToShipperApi> res) {
                                    if (!isAdded()) return;
                                    if (res.isSuccessful()) {
                                        Toast.makeText(requireContext(), "Đã thêm giấy tờ thành công!", Toast.LENGTH_SHORT).show();
                                    } else {
                                        Toast.makeText(requireContext(), docLoi(res), Toast.LENGTH_LONG).show();
                                    }
                                }
                                @Override
                                public void onFailure(@NonNull Call<ApiService.GiayToShipperApi> c, @NonNull Throwable t) {
                                    if (!isAdded()) return;
                                    Toast.makeText(requireContext(), "Lỗi mạng khi thêm giấy tờ!", Toast.LENGTH_SHORT).show();
                                }
                            });
                })
                .setNegativeButton("Hủy", null)
                .create();

        dialog.setOnShowListener(d -> {
            if (dialog.getWindow() != null) {
                dialog.getWindow().setBackgroundDrawable(
                        ContextCompat.getDrawable(ctx, R.drawable.bg_dialog_surface));
            }
            if (dialog.getButton(AlertDialog.BUTTON_POSITIVE) != null) {
                dialog.getButton(AlertDialog.BUTTON_POSITIVE).setTextColor(
                        ContextCompat.getColor(ctx, R.color.brand_primary));
            }
            if (dialog.getButton(AlertDialog.BUTTON_NEGATIVE) != null) {
                dialog.getButton(AlertDialog.BUTTON_NEGATIVE).setTextColor(
                        ContextCompat.getColor(ctx, R.color.text_secondary));
            }
        });
        dialog.show();
    }

    private String docLoi(Response<?> response) {
        try {
            if (response.errorBody() != null) {
                JSONObject json = new JSONObject(response.errorBody().string());
                if (json.has("loi")) return json.getString("loi");
            }
        } catch (Exception ignored) {}
        return "Lỗi mã: " + response.code();
    }

    private void hienThiLoiMang(String thongBao) {
        rvShipper.setVisibility(View.GONE);
        tvTrongShipper.setVisibility(View.GONE);
        layoutLoiShipper.setVisibility(View.VISIBLE);
        tvThongBaoLoiShipper.setText(thongBao);
        tvThongKeShipper.setText("Không tải được dữ liệu");
    }

    private void xuLyHetPhien() {
        AppDataCache.xoaTatCa();
        requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE).edit().clear().apply();
        Toast.makeText(requireContext(), "Phiên đăng nhập đã hết hạn!", Toast.LENGTH_SHORT).show();
        Intent intent = new Intent(requireContext(), LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        requireActivity().finish();
    }
}
