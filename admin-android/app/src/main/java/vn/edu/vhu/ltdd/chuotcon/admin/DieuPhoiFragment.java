package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.EditText;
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


public class DieuPhoiFragment extends Fragment {

    private static final String TAG = "ChuotCon_Admin";

    private final List<DonHang> danhSachGoc = new ArrayList<>();
    private final List<DonHang> danhSachHienThi = new ArrayList<>();

    private DonHangAdapter adapter;
    private RecyclerView rvDonHang;
    private TextView tvSoLuongDon, tvDanhSachRong;
    private EditText edtLocPhuong;
    private ProgressBar progressBar;
    private ChipGroup chipGroupTrongLuong;
    private String token;

    @Nullable
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container,
                             @Nullable Bundle savedInstanceState) {
        return inflater.inflate(R.layout.fragment_dieu_phoi, container, false);
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);

        rvDonHang = view.findViewById(R.id.rvDonHang);
        tvSoLuongDon = view.findViewById(R.id.tvSoLuongDon);
        tvDanhSachRong = view.findViewById(R.id.tvDanhSachRong);
        edtLocPhuong = view.findViewById(R.id.edtLocPhuong);
        progressBar = view.findViewById(R.id.progressBar);
        chipGroupTrongLuong = view.findViewById(R.id.chipGroupTrongLuong);

        SharedPreferences pref = requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE);
        token = pref.getString("TOKEN", null);

        view.findViewById(R.id.btnDangXuat).setOnClickListener(v -> hienThiHopThoaiDangXuat());
        view.findViewById(R.id.btnTaoDon).setOnClickListener(v ->
                startActivity(new Intent(requireContext(), TaoSuaDonActivity.class)));

        rvDonHang.setLayoutManager(new LinearLayoutManager(requireContext()));
        adapter = new DonHangAdapter(danhSachHienThi, this::hienThiDialogChonShipper);
        rvDonHang.setAdapter(adapter);

        // Ép màu dịu mắt cho các Chip lọc trọng lượng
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
        for (int i = 0; i < chipGroupTrongLuong.getChildCount(); i++) {
            Chip chip = (Chip) chipGroupTrongLuong.getChildAt(i);
            chip.setChipBackgroundColor(bgList);
            chip.setTextColor(textList);
            chip.setChipStrokeColor(strokeList);
            chip.setChipStrokeWidth(2f);
        }

        chipGroupTrongLuong.setOnCheckedStateChangeListener((group, checkedIds) -> locDonHang());

        edtLocPhuong.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void afterTextChanged(Editable s) {}
            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                locDonHang();
            }
        });
    }

    @Override
    public void onResume() {
        super.onResume();
        if (token != null && !token.isEmpty()) {
            if (!AppDataCache.canTaiLaiDon && !AppDataCache.danhSachDon.isEmpty()) {
                napDonChoGanTuDanhSach(AppDataCache.danhSachDon);
            } else {
                goiApiLayDanhSachDonThat();
            }
        }
    }

    private void goiApiLayDanhSachDonThat() {
        progressBar.setVisibility(View.VISIBLE);
        rvDonHang.setVisibility(View.GONE);
        tvDanhSachRong.setVisibility(View.GONE);
        tvSoLuongDon.setText("Đang tải dữ liệu từ máy chủ Render...");
        Log.d(TAG, "Bắt đầu gọi API lấy danh sách đơn chưa gán");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachDon("Bearer " + token, null).enqueue(new Callback<List<ApiService.DonHangApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.DonHangApi>> call,
                                   @NonNull Response<List<ApiService.DonHangApi>> response) {
                if (!isAdded()) return;
                progressBar.setVisibility(View.GONE);
                rvDonHang.setVisibility(View.VISIBLE);

                if (response.isSuccessful() && response.body() != null) {
                    AppDataCache.luuDanhSachDon(response.body());
                    napDonChoGanTuDanhSach(response.body());
                    Log.d(TAG, "Tải thành công " + danhSachGoc.size() + " đơn chờ gán từ Render");
                } else if (response.code() == 401) {
                    Toast.makeText(requireContext(), "Phiên đăng nhập đã hết hạn!", Toast.LENGTH_SHORT).show();
                    thucHienDangXuat();
                } else {
                    tvSoLuongDon.setText("Lỗi tải dữ liệu (Mã: " + response.code() + ")");
                    Log.e(TAG, "Lỗi từ máy chủ, mã: " + response.code());
                    new AlertDialog.Builder(requireContext())
                            .setTitle("Lỗi máy chủ (" + response.code() + ")")
                            .setMessage("Không tải được danh sách đơn. Vui lòng thử lại.")
                            .setPositiveButton("Thử lại", (d, w) -> goiApiLayDanhSachDonThat())
                            .setNegativeButton("Đóng", null)
                            .show();
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.DonHangApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                progressBar.setVisibility(View.GONE);
                tvSoLuongDon.setText("Mất kết nối mạng");
                Log.e(TAG, "Lỗi kết nối mạng: " + t.getMessage(), t);
                new AlertDialog.Builder(requireContext())
                        .setTitle("Không kết nối được máy chủ")
                        .setMessage("Vui lòng kiểm tra Wi-Fi/4G hoặc đợi máy chủ Render khởi động lại rồi bấm Thử lại.")
                        .setPositiveButton("Thử lại", (d, w) -> goiApiLayDanhSachDonThat())
                        .setNegativeButton("Đóng", null)
                        .show();
            }
        });
    }
    private void napDonChoGanTuDanhSach(List<ApiService.DonHangApi> tatCaDon) {
        progressBar.setVisibility(View.GONE);
        rvDonHang.setVisibility(View.VISIBLE);
        danhSachGoc.clear();
        for (ApiService.DonHangApi apiItem : tatCaDon) {
            if (!"CHUA_GAN".equals(apiItem.trang_thai) && !"CHO_GIAO_LAI".equals(apiItem.trang_thai)) {
                continue;
            }
            double kg = 0.0;
            int cod = 0;
            try {
                if (apiItem.trong_luong != null) kg = Double.parseDouble(apiItem.trong_luong);
                if (apiItem.tien_cod != null) cod = (int) Double.parseDouble(apiItem.tien_cod);
            } catch (Exception ignored) {}

            danhSachGoc.add(new DonHang(
                    apiItem.id, apiItem.ma_van_don, apiItem.nguoi_nhan,
                    apiItem.sdt_nhan, apiItem.dia_chi, apiItem.phuong_xa, kg, cod
            ));
        }
        locDonHang();
    }
    private void locDonHang() {
        String tuKhoa = edtLocPhuong.getText().toString().trim().toLowerCase();
        int idNutChon = chipGroupTrongLuong.getCheckedChipId();
        danhSachHienThi.clear();

        for (DonHang don : danhSachGoc) {
            String phuong = don.getPhuongXa() != null ? don.getPhuongXa().toLowerCase() : "";
            String diaChi = don.getDiaChi() != null ? don.getDiaChi().toLowerCase() : "";
            boolean hopLePhuong = tuKhoa.isEmpty() || phuong.contains(tuKhoa) || diaChi.contains(tuKhoa);

            String nhomTrongLuong = "TAT_CA";
            if (idNutChon == R.id.chipNhe) nhomTrongLuong = "NHE";
            else if (idNutChon == R.id.chipVua) nhomTrongLuong = "VUA";
            else if (idNutChon == R.id.chipNang) nhomTrongLuong = "NANG";

            boolean hopLeTrongLuong = DieuPhoiUtil.khopNhomTrongLuong(don.getTrongLuong(), nhomTrongLuong);
            if (hopLePhuong && hopLeTrongLuong) {
                danhSachHienThi.add(don);
            }
        }

        adapter.notifyDataSetChanged();
        tvSoLuongDon.setText("Đơn chưa gán: " + danhSachHienThi.size());

        if (danhSachHienThi.isEmpty()) {
            tvDanhSachRong.setVisibility(View.VISIBLE);
            rvDonHang.setVisibility(View.GONE);
        } else {
            tvDanhSachRong.setVisibility(View.GONE);
            rvDonHang.setVisibility(View.VISIBLE);
        }
    }

    private void hienThiHopThoaiDangXuat() {
        new AlertDialog.Builder(requireContext())
                .setTitle("Đăng xuất")
                .setMessage("Bạn có chắc chắn muốn đăng xuất?")
                .setPositiveButton("Đăng xuất", (dialog, which) -> thucHienDangXuat())
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void thucHienDangXuat() {
        AppDataCache.xoaTatCa();
        requireContext().getSharedPreferences("ChuotConPref", Context.MODE_PRIVATE).edit().clear().apply();
        Intent intent = new Intent(requireContext(), LoginActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
        startActivity(intent);
        requireActivity().finish();
    }

    private void hienThiDialogChonShipper(DonHang donHang) {
        Toast.makeText(requireContext(), "Đang tải danh sách Shipper...", Toast.LENGTH_SHORT).show();

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhSachShipper("Bearer " + token).enqueue(new Callback<List<ApiService.ShipperApi>>() {
            @Override
            public void onResponse(@NonNull Call<List<ApiService.ShipperApi>> call,
                                   @NonNull Response<List<ApiService.ShipperApi>> response) {
                if (!isAdded()) return;
                if (response.isSuccessful() && response.body() != null && !response.body().isEmpty()) {
                    List<ApiService.ShipperApi> danhSachShipper = response.body();
                    String[] tenShippers = new String[danhSachShipper.size()];
                    for (int i = 0; i < danhSachShipper.size(); i++) {
                        ApiService.ShipperApi s = danhSachShipper.get(i);
                        String trangThai;
                        if ("NGHI".equals(s.trang_thai)) {
                            trangThai = "ĐANG NGHỈ";
                        } else if (s.so_don_dang_cam >= s.so_don_toi_da) {
                            trangThai = "ĐẦY ĐƠN";
                        } else {
                            trangThai = "Rảnh";
                        }
                        tenShippers[i] = s.ho_ten + " (" + s.so_don_dang_cam + "/" + s.so_don_toi_da + " đơn - " + trangThai + ")";
                    }

                    new AlertDialog.Builder(requireContext())
                            .setTitle("Chọn Shipper cho đơn #" + donHang.getMaDon())
                            .setItems(tenShippers, (dialog, which) ->
                                    xacNhanVaGanDon(donHang, danhSachShipper.get(which)))
                            .setNegativeButton("Đóng", null)
                            .show();
                } else {
                    Toast.makeText(requireContext(), "Không thể lấy danh sách Shipper!", Toast.LENGTH_SHORT).show();
                }
            }

            @Override
            public void onFailure(@NonNull Call<List<ApiService.ShipperApi>> call, @NonNull Throwable t) {
                if (!isAdded()) return;
                Toast.makeText(requireContext(), "Lỗi mạng khi tải Shipper: " + t.getMessage(), Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void xacNhanVaGanDon(DonHang donHang, ApiService.ShipperApi shipper) {
        if (!DieuPhoiUtil.duocPhepGanDon(shipper.trang_thai, shipper.so_don_dang_cam, shipper.so_don_toi_da)) {
            String lyDo = DieuPhoiUtil.lyDoKhongTheGan(shipper.trang_thai, shipper.so_don_dang_cam, shipper.so_don_toi_da);
            new AlertDialog.Builder(requireContext())
                    .setTitle("Không thể gán đơn!")
                    .setMessage(shipper.ho_ten + ": " + lyDo)
                    .setPositiveButton("Đã hiểu", null)
                    .show();
            return;
        }

        new AlertDialog.Builder(requireContext())
                .setTitle("Xác nhận gán đơn")
                .setMessage("Bạn có chắc chắn muốn gán đơn #" + donHang.getMaDon() + " cho " + shipper.ho_ten + "?")
                .setPositiveButton("Gán đơn", (dialog, which) ->
                        thucHienGoiApiGanDon(donHang.getId(), shipper.id, shipper.ho_ten))
                .setNegativeButton("Hủy", null)
                .show();
    }

    private void thucHienGoiApiGanDon(int donHangId, int shipperId, String tenShipper) {
        Toast.makeText(requireContext(), "Đang gửi lệnh gán đơn...", Toast.LENGTH_SHORT).show();

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.ganShipperChoDon("Bearer " + token, donHangId, new ApiService.GanShipperRequest(shipperId))
                .enqueue(new Callback<Object>() {
                    @Override
                    public void onResponse(@NonNull Call<Object> call, @NonNull Response<Object> response) {
                        if (!isAdded()) return;
                        if (response.isSuccessful()) {
                            AppDataCache.danhDauDonThayDoi();
                            AppDataCache.danhDauShipperThayDoi();
                            Toast.makeText(requireContext(), "Gán đơn thành công cho " + tenShipper + "!", Toast.LENGTH_LONG).show();
                            goiApiLayDanhSachDonThat();
                        } else {
                            Toast.makeText(requireContext(), "Gán thất bại (Mã lỗi: " + response.code() + ")", Toast.LENGTH_SHORT).show();
                        }
                    }

                    @Override
                    public void onFailure(@NonNull Call<Object> call, @NonNull Throwable t) {
                        if (!isAdded()) return;
                        Toast.makeText(requireContext(), "Lỗi kết nối khi gán đơn: " + t.getMessage(), Toast.LENGTH_SHORT).show();
                    }
                });
    }
}
