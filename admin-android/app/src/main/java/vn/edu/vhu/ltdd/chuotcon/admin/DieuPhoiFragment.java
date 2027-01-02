package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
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
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.card.MaterialCardView;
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

        EdgeToEdgeUtil.apDungTopInset(view.findViewById(R.id.headerDieuPhoi));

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

            DonHang don = new DonHang(
                    apiItem.id, apiItem.ma_van_don, apiItem.nguoi_nhan,
                    apiItem.sdt_nhan, apiItem.dia_chi, apiItem.phuong_xa, kg, cod
            );
            don.setKhuVuc(apiItem.khu_vuc_id, apiItem.ten_khu_vuc);
            danhSachGoc.add(don);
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
        AlertDialog dialog = new AlertDialog.Builder(requireContext())
                .setTitle("Đăng xuất")
                .setMessage("Bạn có chắc chắn muốn đăng xuất?")
                .setPositiveButton("Đăng xuất", (d, which) -> thucHienDangXuat())
                .setNegativeButton("Hủy", null)
                .create();
        apDungStyleDialog(dialog);
        dialog.show();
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
                    Context ctx = requireContext();
                    View dialogView = LayoutInflater.from(ctx).inflate(R.layout.dialog_chon_shipper, null);
                    TextView tvMaDon = dialogView.findViewById(R.id.tvChonShipperMaDon);
                    RecyclerView rvShipper = dialogView.findViewById(R.id.rvChonShipper);
                    String khuVucDon = DieuPhoiUtil.dinhDangKhuVuc(donHang.getTenKhuVuc(), donHang.getPhuongXa());
                    String thongTinDon = "Đơn #" + donHang.getMaDon() + "  •  " + donHang.getTrongLuong() + " kg";
                    if (!"Chưa rõ khu vực".equals(khuVucDon)) {
                        thongTinDon += "  •  " + khuVucDon;
                    }
                    tvMaDon.setText(thongTinDon);

                    AlertDialog dialog = new AlertDialog.Builder(ctx)
                            .setView(dialogView)
                            .setNegativeButton("Đóng", null)
                            .create();

                    rvShipper.setLayoutManager(new LinearLayoutManager(ctx));
                    rvShipper.setAdapter(new RecyclerView.Adapter<RecyclerView.ViewHolder>() {
                        @NonNull
                        @Override
                        public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
                            View row = LayoutInflater.from(ctx).inflate(R.layout.item_chon_shipper, parent, false);
                            return new RecyclerView.ViewHolder(row) {};
                        }

                        @Override
                        public void onBindViewHolder(@NonNull RecyclerView.ViewHolder holder, int position) {
                            View row = holder.itemView;
                            ApiService.ShipperApi s = danhSachShipper.get(position);
                            TextView tvTen = row.findViewById(R.id.tvChonShipperTen);
                            TextView tvTai = row.findViewById(R.id.tvChonShipperTai);
                            TextView tvKhuVuc = row.findViewById(R.id.tvChonShipperKhuVuc);
                            MaterialCardView cardTt = row.findViewById(R.id.cardChonShipperTrangThai);
                            TextView tvTt = row.findViewById(R.id.tvChonShipperTrangThai);

                            tvTen.setText(s.ho_ten);
                            tvTai.setText("Đang cầm: " + s.so_don_dang_cam + "/" + s.so_don_toi_da + " đơn");

                            String khuVucText = DieuPhoiUtil.dinhDangKhuVuc(s.ten_khu_vuc, s.phuong_xa);
                            boolean cungKhuVuc = DieuPhoiUtil.khopKhuVuc(
                                    donHang.getKhuVucId(), donHang.getTenKhuVuc(), donHang.getPhuongXa(),
                                    s.khu_vuc_phu_trach, s.ten_khu_vuc, s.phuong_xa
                            );
                            if (cungKhuVuc) {
                                tvKhuVuc.setText("Khu vực: " + khuVucText + " • Cùng khu vực");
                                tvKhuVuc.setTextColor(ContextCompat.getColor(ctx, R.color.info_blue));
                            } else {
                                tvKhuVuc.setText("Khu vực: " + khuVucText);
                                tvKhuVuc.setTextColor(ContextCompat.getColor(ctx, R.color.text_muted));
                            }

                            if ("NGHI".equals(s.trang_thai)) {
                                TrangThaiUiUtil.apDungBadgeShipper(ctx, cardTt, tvTt, "NGHI");
                                tvTt.setText("Đang nghỉ");
                                tvTen.setTextColor(ContextCompat.getColor(ctx, R.color.text_muted));
                            } else if (s.so_don_dang_cam >= s.so_don_toi_da) {
                                tvTt.setText("Đầy đơn");
                                tvTt.setTextColor(ContextCompat.getColor(ctx, R.color.brand_primary));
                                cardTt.setCardBackgroundColor(ContextCompat.getColor(ctx, R.color.brand_soft));
                                cardTt.setStrokeColor(ContextCompat.getColor(ctx, R.color.brand_soft_border));
                                tvTen.setTextColor(ContextCompat.getColor(ctx, R.color.text_muted));
                            } else {
                                TrangThaiUiUtil.apDungBadgeShipper(ctx, cardTt, tvTt, "RANH");
                                tvTen.setTextColor(ContextCompat.getColor(ctx, R.color.text_primary));
                            }

                            row.setOnClickListener(v -> {
                                int pos = holder.getBindingAdapterPosition();
                                if (pos != RecyclerView.NO_POSITION) {
                                    dialog.dismiss();
                                    xacNhanVaGanDon(donHang, danhSachShipper.get(pos));
                                }
                            });
                        }

                        @Override
                        public int getItemCount() {
                            return danhSachShipper.size();
                        }
                    });
                    apDungStyleDialog(dialog);
                    dialog.show();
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
            AlertDialog dialog = new AlertDialog.Builder(requireContext())
                    .setTitle("Không thể gán đơn!")
                    .setMessage(shipper.ho_ten + ": " + lyDo)
                    .setPositiveButton("Đã hiểu", null)
                    .create();
            apDungStyleDialog(dialog);
            dialog.show();
            return;
        }

        AlertDialog dialog = new AlertDialog.Builder(requireContext())
                .setTitle("Xác nhận gán đơn")
                .setMessage("Bạn có chắc chắn muốn gán đơn #" + donHang.getMaDon() + " cho " + shipper.ho_ten + "?")
                .setPositiveButton("Gán đơn", (d, which) ->
                        thucHienGoiApiGanDon(donHang.getId(), shipper.id, shipper.ho_ten))
                .setNegativeButton("Hủy", null)
                .create();
        apDungStyleDialog(dialog);
        dialog.show();
    }

    private void apDungStyleDialog(AlertDialog dialog) {
        dialog.setOnShowListener(d -> {
            if (!isAdded()) return;
            Context ctx = requireContext();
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
