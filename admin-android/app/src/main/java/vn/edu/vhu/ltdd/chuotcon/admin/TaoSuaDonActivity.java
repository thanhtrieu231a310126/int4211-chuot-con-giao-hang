package vn.edu.vhu.ltdd.chuotcon.admin;

import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.content.ContextCompat;

import com.google.android.material.button.MaterialButton;

import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;


public class TaoSuaDonActivity extends AppCompatActivity {

    private static final String TAG = "ChuotCon_Admin";

    private EditText edtNguoiNhan, edtSdtNhan, edtDiaChi, edtTrongLuong, edtTienCod;
    private EditText edtNguoiGui, edtDiaChiLay, edtMaVanDon, edtGhiChuDon;
    private Spinner spKhuVuc;
    private MaterialButton btnChonHanGiao, btnLuuDonHang;

    private final List<ApiService.KhuVucApi> danhSachKhuVuc = new ArrayList<>();
    private ArrayAdapter<ApiService.KhuVucApi> adapterKhuVuc;

    private String token;
    private int donId = -1;          // <= 0: Tạo mới | > 0: Sửa đơn
    private int khuVucIdBanDau = -1;
    private Calendar lichHanGiao;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_tao_sua_don);

        EdgeToEdgeUtil.apDungTopInset(findViewById(R.id.headerTaoSuaDon));
        EdgeToEdgeUtil.apDungBottomInset(findViewById(R.id.scrollTaoSuaDon));

        token = getSharedPreferences("ChuotConPref", MODE_PRIVATE).getString("TOKEN", null);
        if (token == null || token.isEmpty()) {
            finish();
            return;
        }

        // Ánh xạ view
        TextView tvTieuDe = findViewById(R.id.tvTieuDeTaoSua);
        TextView tvMoTa = findViewById(R.id.tvMoTaTaoSua);
        edtNguoiNhan = findViewById(R.id.edtNguoiNhan);
        edtSdtNhan = findViewById(R.id.edtSdtNhan);
        edtDiaChi = findViewById(R.id.edtDiaChi);
        edtTrongLuong = findViewById(R.id.edtTrongLuong);
        edtTienCod = findViewById(R.id.edtTienCod);
        edtNguoiGui = findViewById(R.id.edtNguoiGui);
        edtDiaChiLay = findViewById(R.id.edtDiaChiLay);
        edtMaVanDon = findViewById(R.id.edtMaVanDon);
        edtGhiChuDon = findViewById(R.id.edtGhiChuDon);
        spKhuVuc = findViewById(R.id.spKhuVuc);
        btnChonHanGiao = findViewById(R.id.btnChonHanGiao);
        btnLuuDonHang = findViewById(R.id.btnLuuDonHang);

        findViewById(R.id.btnQuayLaiTaoDon).setOnClickListener(v -> finish());

        // Mặc định hạn giao là +4 tiếng so với hiện tại (giờ VN)
        lichHanGiao = Calendar.getInstance(TimeZone.getTimeZone("GMT+7"));
        lichHanGiao.add(Calendar.HOUR_OF_DAY, 4);

        // Kiểm tra xem đang mở chế độ Sửa đơn hay Tạo đơn
        Intent intent = getIntent();
        donId = intent.getIntExtra("DON_ID", -1);
        if (donId > 0) {
            String maVanDon = intent.getStringExtra("MA_VAN_DON");
            tvTieuDe.setText("Sửa Đơn #" + (maVanDon != null ? maVanDon : donId));
            tvMoTa.setText("Chỉ sửa được khi shipper chưa lấy hàng");
            btnLuuDonHang.setText("Lưu thay đổi");

            edtNguoiNhan.setText(intent.getStringExtra("NGUOI_NHAN"));
            edtSdtNhan.setText(intent.getStringExtra("SDT_NHAN"));
            edtDiaChi.setText(intent.getStringExtra("DIA_CHI"));
            edtTrongLuong.setText(intent.getStringExtra("TRONG_LUONG"));
            edtTienCod.setText(intent.getStringExtra("TIEN_COD"));
            edtNguoiGui.setText(intent.getStringExtra("NGUOI_GUI"));
            edtDiaChiLay.setText(intent.getStringExtra("DIA_CHI_LAY"));
            edtGhiChuDon.setText(intent.getStringExtra("GHI_CHU"));
            edtMaVanDon.setVisibility(View.GONE); // PUT /don-giao/:id không sửa mã vận đơn

            khuVucIdBanDau = intent.getIntExtra("KHU_VUC_ID", -1);
            docHanGiaoCu(intent.getStringExtra("HAN_GIAO"));
        }

        // Khôi phục hạn giao và khu vực đã chọn khi xoay màn hình
        if (savedInstanceState != null) {
            if (savedInstanceState.containsKey("KEY_HAN_GIAO_MS")) {
                lichHanGiao.setTimeInMillis(savedInstanceState.getLong("KEY_HAN_GIAO_MS"));
            }
            khuVucIdBanDau = savedInstanceState.getInt("KEY_KHU_VUC_ID", khuVucIdBanDau);
        }

        capNhatNhanHanGiao();
        btnChonHanGiao.setOnClickListener(v -> moChonNgayGio());
        btnLuuDonHang.setOnClickListener(v -> guiDuLieuDon());

        cauHinhSpinnerKhuVuc();
        taiDanhMucKhuVuc();
    }

    @Override
    protected void onSaveInstanceState(@NonNull Bundle outState) {
        super.onSaveInstanceState(outState);
        if (lichHanGiao != null) {
            outState.putLong("KEY_HAN_GIAO_MS", lichHanGiao.getTimeInMillis());
        }
        int khuVucDangChon = khuVucIdBanDau;
        if (spKhuVuc != null && spKhuVuc.getSelectedItem() instanceof ApiService.KhuVucApi) {
            khuVucDangChon = ((ApiService.KhuVucApi) spKhuVuc.getSelectedItem()).id;
        }
        outState.putInt("KEY_KHU_VUC_ID", khuVucDangChon);
    }

    private void cauHinhSpinnerKhuVuc() {
        adapterKhuVuc = new ArrayAdapter<ApiService.KhuVucApi>(
                this, android.R.layout.simple_spinner_item, danhSachKhuVuc) {
            @NonNull
            @Override
            public View getView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaDonActivity.this, R.color.text_primary));
                tv.setTextSize(14f);
                return tv;
            }

            @Override
            public View getDropDownView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                TextView tv = (TextView) super.getDropDownView(position, convertView, parent);
                tv.setTextColor(ContextCompat.getColor(TaoSuaDonActivity.this, R.color.text_primary));
                tv.setBackgroundColor(ContextCompat.getColor(TaoSuaDonActivity.this, R.color.bg_surface));
                tv.setPadding(24, 24, 24, 24);
                return tv;
            }
        };
        adapterKhuVuc.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spKhuVuc.setAdapter(adapterKhuVuc);
    }

    private void taiDanhMucKhuVuc() {
        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        apiService.layDanhMuc("Bearer " + token).enqueue(new Callback<ApiService.DanhMucResponse>() {
            @Override
            public void onResponse(Call<ApiService.DanhMucResponse> call, Response<ApiService.DanhMucResponse> response) {
                if (response.isSuccessful() && response.body() != null && response.body().khuVuc != null) {
                    danhSachKhuVuc.clear();
                    danhSachKhuVuc.addAll(response.body().khuVuc);
                    adapterKhuVuc.notifyDataSetChanged();

                    // Nếu đang sửa đơn -> chọn sẵn đúng khu vực của đơn
                    if (khuVucIdBanDau > 0) {
                        for (int i = 0; i < danhSachKhuVuc.size(); i++) {
                            if (danhSachKhuVuc.get(i).id == khuVucIdBanDau) {
                                spKhuVuc.setSelection(i);
                                break;
                            }
                        }
                    }
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    Toast.makeText(TaoSuaDonActivity.this, "Không tải được danh sách khu vực", Toast.LENGTH_SHORT).show();
                }
            }

            @Override
            public void onFailure(Call<ApiService.DanhMucResponse> call, Throwable t) {
                Log.e(TAG, "Lỗi tải danh mục khu vực", t);
                Toast.makeText(TaoSuaDonActivity.this, "Mất kết nối khi tải khu vực", Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void moChonNgayGio() {
        int nam = lichHanGiao.get(Calendar.YEAR);
        int thang = lichHanGiao.get(Calendar.MONTH);
        int ngay = lichHanGiao.get(Calendar.DAY_OF_MONTH);

        new DatePickerDialog(this, (view, y, m, d) -> {
            int gio = lichHanGiao.get(Calendar.HOUR_OF_DAY);
            int phut = lichHanGiao.get(Calendar.MINUTE);
            new TimePickerDialog(this, (timeView, h, min) -> {
                lichHanGiao.set(y, m, d, h, min, 0);
                capNhatNhanHanGiao();
            }, gio, phut, true).show();
        }, nam, thang, ngay).show();
    }

    private void capNhatNhanHanGiao() {
        String hienThi = String.format(Locale.US, "%02d/%02d/%04d  %02d:%02d",
                lichHanGiao.get(Calendar.DAY_OF_MONTH),
                lichHanGiao.get(Calendar.MONTH) + 1,
                lichHanGiao.get(Calendar.YEAR),
                lichHanGiao.get(Calendar.HOUR_OF_DAY),
                lichHanGiao.get(Calendar.MINUTE));
        btnChonHanGiao.setText(hienThi);
    }

    private void docHanGiaoCu(String iso) {
        if (iso == null || iso.length() < 19) return;
        try {
            SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
            sdf.setTimeZone(TimeZone.getTimeZone("UTC"));
            Date date = sdf.parse(iso.substring(0, 19));
            if (date != null) {
                lichHanGiao.setTime(date);
            }
        } catch (Exception ignored) {}
    }

    private String taoChuoiIsoHanGiao() {
        return String.format(Locale.US, "%04d-%02d-%02dT%02d:%02d:00+07:00",
                lichHanGiao.get(Calendar.YEAR),
                lichHanGiao.get(Calendar.MONTH) + 1,
                lichHanGiao.get(Calendar.DAY_OF_MONTH),
                lichHanGiao.get(Calendar.HOUR_OF_DAY),
                lichHanGiao.get(Calendar.MINUTE));
    }

    private void guiDuLieuDon() {
        String nguoiNhan = layChuoi(edtNguoiNhan);
        String sdtNhan = layChuoi(edtSdtNhan);
        String diaChi = layChuoi(edtDiaChi);
        String strKg = layChuoi(edtTrongLuong);
        String strCod = layChuoi(edtTienCod);

        if (nguoiNhan.isEmpty()) {
            edtNguoiNhan.setError("Vui lòng nhập tên người nhận");
            edtNguoiNhan.requestFocus();
            return;
        }
        if (!sdtNhan.matches("^0\\d{9,10}$")) {
            edtSdtNhan.setError("SĐT phải gồm 10–11 chữ số, bắt đầu bằng 0");
            edtSdtNhan.requestFocus();
            return;
        }
        if (diaChi.isEmpty()) {
            edtDiaChi.setError("Vui lòng nhập địa chỉ giao");
            edtDiaChi.requestFocus();
            return;
        }
        if (danhSachKhuVuc.isEmpty() || spKhuVuc.getSelectedItem() == null) {
            Toast.makeText(this, "Đang tải khu vực, vui lòng chờ giây lát!", Toast.LENGTH_SHORT).show();
            return;
        }

        double trongLuong, tienCod;
        try {
            trongLuong = Double.parseDouble(strKg);
            if (trongLuong <= 0 || trongLuong > 1000) {
                edtTrongLuong.setError("Trọng lượng từ 0.1 đến 1000 kg");
                edtTrongLuong.requestFocus();
                return;
            }
        } catch (Exception e) {
            edtTrongLuong.setError("Trọng lượng không hợp lệ");
            edtTrongLuong.requestFocus();
            return;
        }

        try {
            tienCod = strCod.isEmpty() ? 0 : Double.parseDouble(strCod);
            if (tienCod < 0) {
                edtTienCod.setError("Tiền COD phải từ 0 trở lên");
                edtTienCod.requestFocus();
                return;
            }
        } catch (Exception e) {
            edtTienCod.setError("Tiền COD không hợp lệ");
            edtTienCod.requestFocus();
            return;
        }

        ApiService.KhuVucApi kv = (ApiService.KhuVucApi) spKhuVuc.getSelectedItem();

        ApiService.TaoSuaDonRequest body = new ApiService.TaoSuaDonRequest();
        body.nguoiNhan = nguoiNhan;
        body.sdtNhan = sdtNhan;
        body.diaChi = diaChi;
        body.khuVucId = kv.id;
        body.trongLuong = trongLuong;
        body.tienCod = tienCod;
        body.hanGiao = taoChuoiIsoHanGiao();

        String nguoiGui = layChuoi(edtNguoiGui);
        String diaChiLay = layChuoi(edtDiaChiLay);
        String ghiChu = layChuoi(edtGhiChuDon);
        String maVanDon = layChuoi(edtMaVanDon);

        if (donId > 0) {
            // Chế độ Sửa: gửi "" để xóa nếu người dùng xóa trắng trường không bắt buộc
            body.nguoiGui = nguoiGui;
            body.diaChiLay = diaChiLay;
            body.ghiChu = ghiChu;
        } else {
            // Chế độ Tạo mới: để trống thì gửi null để backend tự sinh hoặc bỏ qua
            body.nguoiGui = nguoiGui.isEmpty() ? null : nguoiGui;
            body.diaChiLay = diaChiLay.isEmpty() ? null : diaChiLay;
            body.ghiChu = ghiChu.isEmpty() ? null : ghiChu;
            body.maVanDon = maVanDon.isEmpty() ? null : maVanDon;
        }

        btnLuuDonHang.setEnabled(false);
        btnLuuDonHang.setText(donId > 0 ? "Đang lưu..." : "Đang tạo đơn...");

        ApiService apiService = ApiClient.getClient().create(ApiService.class);
        Call<ApiService.DonHangApi> call = (donId > 0)
                ? apiService.suaDon("Bearer " + token, donId, body)
                : apiService.taoDon("Bearer " + token, body);

        call.enqueue(new Callback<ApiService.DonHangApi>() {
            @Override
            public void onResponse(Call<ApiService.DonHangApi> call, Response<ApiService.DonHangApi> response) {
                btnLuuDonHang.setEnabled(true);
                btnLuuDonHang.setText(donId > 0 ? "Lưu thay đổi" : "Tạo đơn hàng");

                if (response.isSuccessful() && response.body() != null) {
                    String msg = (donId > 0)
                            ? "Đã cập nhật đơn #" + response.body().ma_van_don
                            : "Đã tạo đơn #" + response.body().ma_van_don;
                    Toast.makeText(TaoSuaDonActivity.this, msg, Toast.LENGTH_LONG).show();
                    setResult(RESULT_OK);
                    AppDataCache.danhDauDonThayDoi();
                    finish();
                } else if (response.code() == 401) {
                    xuLyHetPhien();
                } else {
                    xuLyLoiBackend(response);
                }
            }

            @Override
            public void onFailure(Call<ApiService.DonHangApi> call, Throwable t) {
                btnLuuDonHang.setEnabled(true);
                btnLuuDonHang.setText(donId > 0 ? "Lưu thay đổi" : "Tạo đơn hàng");
                Log.e(TAG, "Lỗi kết nối khi lưu đơn", t);
                Toast.makeText(TaoSuaDonActivity.this, "Mất kết nối mạng, vui lòng thử lại!", Toast.LENGTH_SHORT).show();
            }
        });
    }

    // Đọc {"loi", "truong"} từ backend để báo lỗi đúng ô nhập
    private void xuLyLoiBackend(Response<?> response) {
        String loi = "Không lưu được đơn (Mã: " + response.code() + ")";
        String truong = null;
        try {
            if (response.errorBody() != null) {
                JSONObject json = new JSONObject(response.errorBody().string());
                if (json.has("loi")) loi = json.getString("loi");
                if (json.has("truong")) truong = json.getString("truong");
            }
        } catch (Exception ignored) {}

        if ("nguoiNhan".equals(truong)) {
            edtNguoiNhan.setError(loi);
            edtNguoiNhan.requestFocus();
        } else if ("sdtNhan".equals(truong)) {
            edtSdtNhan.setError(loi);
            edtSdtNhan.requestFocus();
        } else if ("diaChi".equals(truong)) {
            edtDiaChi.setError(loi);
            edtDiaChi.requestFocus();
        } else if ("trongLuong".equals(truong)) {
            edtTrongLuong.setError(loi);
            edtTrongLuong.requestFocus();
        } else if ("tienCod".equals(truong)) {
            edtTienCod.setError(loi);
            edtTienCod.requestFocus();
        } else if ("maVanDon".equals(truong)) {
            edtMaVanDon.setError(loi);
            edtMaVanDon.requestFocus();
        }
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