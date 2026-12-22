package vn.edu.vhu.ltdd.chuotcon.admin;

import java.util.ArrayList;
import java.util.List;

public class AppDataCache {

    // Dữ liệu lưu tạm trong RAM khi app đang chạy
    public static final List<ApiService.DonHangApi> danhSachDon = new ArrayList<>();
    public static final List<ApiService.ShipperApi> danhSachShipper = new ArrayList<>();
    public static final List<ApiService.PhieuDoiSoatApi> danhSachDoiSoat = new ArrayList<>();
    public static ApiService.BaoCaoHieuSuatResponse baoCaoHieuSuat = null;

    // Cờ đánh dấu: true = cần gọi server tải mới; false = dùng luôn hàng trong cache
    public static boolean canTaiLaiDon = true;
    public static boolean canTaiLaiShipper = true;
    public static boolean canTaiLaiBaoCao = true;

    public static void luuDanhSachDon(List<ApiService.DonHangApi> ds) {
        danhSachDon.clear();
        if (ds != null) danhSachDon.addAll(ds);
        canTaiLaiDon = false;
    }

    public static void luuDanhSachShipper(List<ApiService.ShipperApi> ds) {
        danhSachShipper.clear();
        if (ds != null) danhSachShipper.addAll(ds);
        canTaiLaiShipper = false;
    }

    public static void luuBaoCaoHieuSuat(ApiService.BaoCaoHieuSuatResponse bc) {
        baoCaoHieuSuat = bc;
        canTaiLaiBaoCao = false;
    }

    public static void luuDanhSachDoiSoat(List<ApiService.PhieuDoiSoatApi> ds) {
        danhSachDoiSoat.clear();
        if (ds != null) danhSachDoiSoat.addAll(ds);
    }

    // Gọi khi tạo/sửa đơn, đổi trạng thái đơn, hoặc gán shipper xong
    public static void danhDauDonThayDoi() {
        canTaiLaiDon = true;
        canTaiLaiBaoCao = true;
    }

    // Gọi khi thêm/sửa shipper hoặc gán đơn xong (số đơn đang cầm thay đổi)
    public static void danhDauShipperThayDoi() {
        canTaiLaiShipper = true;
    }

    // Gọi khi Đăng xuất để tài khoản sau đăng nhập không dính cache cũ
    public static void xoaTatCa() {
        danhSachDon.clear();
        danhSachShipper.clear();
        danhSachDoiSoat.clear();
        baoCaoHieuSuat = null;
        canTaiLaiDon = true;
        canTaiLaiShipper = true;
        canTaiLaiBaoCao = true;
    }
}