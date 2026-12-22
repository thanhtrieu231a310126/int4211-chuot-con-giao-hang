package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.os.Bundle;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.HorizontalScrollView;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.chip.Chip;
import com.google.android.material.chip.ChipGroup;

import java.util.ArrayList;
import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class GiamSatFragment extends Fragment {

    private static final String TAG = "ChuotCon_Admin";

    private final List<ApiService.DonHangApi> danhSachGoc = new ArrayList<>();
    private final List<ApiService.DonHangApi> danhSachHienThi = new ArrayList<>();

    private DonTheoDoiAdapter adapter;
    private RecyclerView rvTheoDoiDon;
    private TextView tvTongSoDon, tvDanhSachRong;
    private ProgressBar progressBarTheoDoi;
    private ChipGroup chipGroupTrangThai;
    private HorizontalScrollView hsvTrangThai;
    private String token;

    @Nullable
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container,
                             @Nullable Bundle savedInstanceState) {
        return inflater.inflate(R.layout.fragment_giam_sat, container, false);
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);

        rvTheoDoiDon = view.findViewById(R.id.rvTheoDoiDon);
        tvTongSoDon = view.findViewById(R.id.tvTongSoDon);
        tvDanhSachRong = view.findViewById(R.id.tvDanhSachRong);
        progressBarTheoDoi = view.findViewById(R.id.progressBarTheoDoi);
        chipGroupTrangThai = view.findViewById(R.id.chipGroupTrangThai);
        hsvTrangThai = view.findViewById(R.id.hsvTrangThai);

        view.findViewById(R.id.btnLamMoiGiamSat).setOnClickListener(v -> goiApiLayTatCaDon());

        token = requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE).getString("TOKEN", null);

        rvTheoDoiDon.setLayoutManager(new LinearLayoutManager(requireContext()));
        adapter = new DonTheoDoiAdapter(danhSachHienThi, this::moChiTietDon);
        rvTheoDoiDon.setAdapter(adapter);

        // Ép màu sáng dịu đồng bộ cho 10 chip trạng thái (tránh bị đen trên Xiaomi Dark Mode)
        ColorStateList bgList = new ColorStateList(
                new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}},
                new int[]{Color.parseColor("#F97316"), Color.parseColor("#FFFDF9")}
        );
        ColorStateList textList = new ColorStateList(
                new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}},
                new int[]{Color.parseColor("#FFFFFF"), Color.parseColor("#18181B")}
        );
        ColorStateList strokeList = new ColorStateList(
                new int[][]{new int[]{android.R.attr.state_checked}, new int[]{}},
                new int[]{Color.parseColor("#F97316"), Color.parseColor("#E4DFD7")}
        );
        for (int i = 0; i < chipGroupTrangThai.getChildCount(); i++) {
            Chip chip = (Chip) chipGroupTrangThai.getChildAt(i);
            chip.setChipBackgroundColor(bgList);
            chip.setTextColor(textList);
            chip.setChipStrokeColor(strokeList);
            chip.setChipStrokeWidth(2f);
        }

        chipGroupTrangThai.setOnCheckedStateChangeListener((group, checkedIds) -> {
            if (!checkedIds.isEmpty()) {
                View chipChon = view.findViewById(checkedIds.get(0));
                if (chipChon != null && hsvTrangThai != null) {
                    hsvTrangThai.post(() -> {
                        int scrollX = chipChon.getLeft() - (hsvTrangThai.getWidth() - chipChon.getWidth()) / 2;
                        hsvTrangThai.smoothScrollTo(Math.max(0, scrollX), 0);
                    });
                }
            }
            locDonTheoTrangThai();
        });
    }

    @Override
    public void onResume() {
        super.onResume();
        if (token != null && !token.isEmpty()) {
            if (!AppDataCache.canTaiLaiDon && !AppDataCache.danhSachDon.isEmpty()) {
                progressBarTheoDoi.setVisibility(View.GONE);
                rvTheoDoiDon.setVisibility(View.VISIBLE);
                danhSachGoc.clear();
                danhSachGoc.addAll(AppDataCache.danhSachDon);
                locDonTheoTrangThai();
            } else {
                goiApiLayTatCaDon();
            }
        }
    }

    private void goiApiLayTatCaDon() {
        progressBarTheoDoi.setVisibility(View.VISIBLE);
        rvTheoDoiDon.setVisibility(View.GONE);
        tvDanhSachRong.setVisibility(View.GONE);
        tvTongSoDon.setText("Đang tải dữ liệu...");
        Log.d(TAG, "Bắt đầu gọi API lấy toàn bộ đơn hàng giám sát");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachDon("Bearer " + token, null).enqueue(new Callback<List<ApiService.DonHangApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.DonHangApi>> call,
                                   @NonNull Response<List<ApiService.DonHangApi>> response) {
                if (!isAdded()) return;
                progressBarTheoDoi.setVisibility(View.GONE);
                rvTheoDoiDon.setVisibility(View.VISIBLE);

                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachDon(response.body());
                    danhSachGoc.clear();
                    danhSachGoc.addAll(response.body());
                    locDonTheoTrangThai();
                    Log.d(TAG, "Tải thành công " + danhSachGoc.size() + " đơn giám sát từ Render");
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    tvTongSoDon.setText("Lỗi tải dữ liệu (Mã: " + response.code() + ")");
                    Log.e(TAG, "Lỗi từ máy chủ: " + response.code());
                    new AlertDialog.Builder(requireContext())
                            .setTitle("Lỗi máy chủ (" + response.code() + ")")
                            .setMessage("Không tải được danh sách đơn giám sát.")
                            .setPositiveButton("Thử lại", (d, w) -> goiApiLayTatCaDon())
                            .setNegativeButton("Đóng", null)
                            .show();
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.DonHangApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                progressBarTheoDoi.setVisibility(View.GONE);
                tvTongSoDon.setText("Mất kết nối mạng");
                Log.e(TAG, "Lỗi mạng: " + t.getMessage(), t);
                new AlertDialog.Builder(requireContext())
                        .setTitle("Không kết nối được máy chủ")
                        .setMessage("Vui lòng kiểm tra kết nối mạng rồi bấm Thử lại.")
                        .setPositiveButton("Thử lại", (d, w) -> goiApiLayTatCaDon())
                        .setNegativeButton("Đóng", null)
                        .show();
            }
        });
    }

    private void locDonTheoTrangThai() {
        int idNutChon = chipGroupTrangThai.getCheckedChipId();
        danhSachHienThi.clear();

        for (ApiService.DonHangApi don : danhSachGoc) {
            String tt = don.trang_thai != null ? don.trang_thai : "CHUA_GAN";
            if (idNutChon == R.id.chipChuaGan) {
                if ("CHUA_GAN".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipDaGan) {
                if ("DA_GAN".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipDaLayHang) {
                if ("DA_LAY_HANG".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipDangGiao) {
                if ("DANG_GIAO".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipThanhCong) {
                if ("THANH_CONG".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipThatBai) {
                if ("THAT_BAI".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipChoGiaoLai) {
                if ("CHO_GIAO_LAI".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipHoanTra) {
                if ("DA_HOAN_TRA".equals(tt)) danhSachHienThi.add(don);
            } else if (idNutChon == R.id.chipDaHuy) {
                if ("DA_HUY".equals(tt)) danhSachHienThi.add(don);
            } else {
                danhSachHienThi.add(don);
            }
        }

        adapter.notifyDataSetChanged();
        tvTongSoDon.setText("Hiển thị: " + danhSachHienThi.size() + "/" + danhSachGoc.size() + " đơn");

        if (danhSachHienThi.isEmpty()) {
            tvDanhSachRong.setVisibility(View.VISIBLE);
            rvTheoDoiDon.setVisibility(View.GONE);
        } else {
            tvDanhSachRong.setVisibility(View.GONE);
            rvTheoDoiDon.setVisibility(View.VISIBLE);
        }
    }

    private void moChiTietDon(ApiService.DonHangApi don) {
        Intent intent = new Intent(requireContext(), ChiTietDonActivity.class);
        intent.putExtra("DON_ID", don.id);
        intent.putExtra("MA_VAN_DON", don.ma_van_don);
        intent.putExtra("NGUOI_NHAN", don.nguoi_nhan);
        intent.putExtra("SDT_NHAN", don.sdt_nhan);
        intent.putExtra("DIA_CHI", don.dia_chi);
        intent.putExtra("PHUONG_XA", don.phuong_xa);
        intent.putExtra("TRONG_LUONG", don.trong_luong);
        intent.putExtra("TIEN_COD", don.tien_cod);
        intent.putExtra("TRANG_THAI", don.trang_thai);
        intent.putExtra("TEN_SHIPPER", don.ten_shipper);
        startActivity(intent);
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
