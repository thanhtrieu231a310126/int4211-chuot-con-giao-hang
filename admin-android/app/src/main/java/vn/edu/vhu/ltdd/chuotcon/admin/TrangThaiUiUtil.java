package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.widget.TextView;

import androidx.annotation.ColorRes;
import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;

import com.google.android.material.card.MaterialCardView;

/**
 * Bảng màu & nhãn trạng thái thống nhất cho toàn App Admin Chuột Con.
 * Chỉ phục vụ hiển thị UI (không thay đổi logic hay dữ liệu API).
 */
public final class TrangThaiUiUtil {

    public static final class MauTrangThai {
        public final String nhan;
        @ColorRes public final int mauNenRes;
        @ColorRes public final int mauChuRes;
        @ColorRes public final int mauVienRes;

        public MauTrangThai(String nhan, @ColorRes int mauNenRes,
                            @ColorRes int mauChuRes, @ColorRes int mauVienRes) {
            this.nhan = nhan;
            this.mauNenRes = mauNenRes;
            this.mauChuRes = mauChuRes;
            this.mauVienRes = mauVienRes;
        }
    }

    private TrangThaiUiUtil() {
    }

    @NonNull
    public static MauTrangThai layThongTinDonHang(String trangThai) {
        if ("DA_GAN".equals(trangThai)) {
            return new MauTrangThai("Đã gán", R.color.status_da_gan_bg, R.color.status_da_gan_text, R.color.status_da_gan_bg);
        }
        if ("DA_LAY_HANG".equals(trangThai)) {
            return new MauTrangThai("Đã lấy hàng", R.color.status_da_lay_hang_bg, R.color.status_da_lay_hang_text, R.color.status_da_lay_hang_bg);
        }
        if ("DANG_GIAO".equals(trangThai)) {
            return new MauTrangThai("Đang giao", R.color.status_dang_giao_bg, R.color.status_dang_giao_text, R.color.status_dang_giao_bg);
        }
        if ("THANH_CONG".equals(trangThai)) {
            return new MauTrangThai("Thành công", R.color.status_thanh_cong_bg, R.color.status_thanh_cong_text, R.color.status_thanh_cong_bg);
        }
        if ("CHO_GIAO_LAI".equals(trangThai)) {
            return new MauTrangThai("Chờ giao lại", R.color.status_cho_giao_lai_bg, R.color.status_cho_giao_lai_text, R.color.status_cho_giao_lai_bg);
        }
        if ("THAT_BAI".equals(trangThai)) {
            return new MauTrangThai("Thất bại", R.color.status_that_bai_bg, R.color.status_that_bai_text, R.color.status_that_bai_bg);
        }
        if ("DA_HOAN_TRA".equals(trangThai)) {
            return new MauTrangThai("Đã hoàn trả", R.color.status_da_hoan_tra_bg, R.color.status_da_hoan_tra_text, R.color.status_da_hoan_tra_bg);
        }
        if ("DA_HUY".equals(trangThai)) {
            return new MauTrangThai("Đã hủy", R.color.status_da_huy_bg, R.color.status_da_huy_text, R.color.status_da_huy_bg);
        }
        return new MauTrangThai("Chưa gán", R.color.status_chua_gan_bg, R.color.status_chua_gan_text, R.color.status_chua_gan_bg);
    }

    @NonNull
    public static MauTrangThai layThongTinShipper(String trangThai) {
        if ("NGHI".equals(trangThai)) {
            return new MauTrangThai("Nghỉ", R.color.danger_bg, R.color.danger_text, R.color.danger_border);
        }
        if ("BAN".equals(trangThai)) {
            return new MauTrangThai("Bận", R.color.warning_bg, R.color.warning_text, R.color.warning_border);
        }
        return new MauTrangThai("Rảnh", R.color.success_bg, R.color.success_text, R.color.success_border);
    }

    public static void apDungBadgeShipper(@NonNull Context ctx,
                                            @NonNull MaterialCardView card,
                                            @NonNull TextView tv,
                                            String trangThai) {
        MauTrangThai mau = layThongTinShipper(trangThai);
        tv.setText(mau.nhan);
        tv.setTextColor(ContextCompat.getColor(ctx, mau.mauChuRes));
        card.setCardBackgroundColor(ContextCompat.getColor(ctx, mau.mauNenRes));
        card.setStrokeColor(ContextCompat.getColor(ctx, mau.mauVienRes));
    }

    public static void apDungBadgeDonHang(@NonNull Context ctx,
                                            @NonNull MaterialCardView card,
                                            @NonNull TextView tv,
                                            String trangThai) {
        MauTrangThai mau = layThongTinDonHang(trangThai);
        tv.setText(mau.nhan);
        tv.setTextColor(ContextCompat.getColor(ctx, mau.mauChuRes));
        card.setCardBackgroundColor(ContextCompat.getColor(ctx, mau.mauNenRes));
    }
}
