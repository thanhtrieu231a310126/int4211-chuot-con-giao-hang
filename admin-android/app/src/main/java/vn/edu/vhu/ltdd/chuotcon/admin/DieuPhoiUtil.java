package vn.edu.vhu.ltdd.chuotcon.admin;
public class DieuPhoiUtil {

    // 1. Kiểm tra Shipper có đủ điều kiện nhận thêm đơn không (BR-04)
    public static boolean duocPhepGanDon(String trangThaiShipper, int dangCam, int toiDa) {
        if ("NGHI".equals(trangThaiShipper)) {
            return false;
        }
        if (toiDa <= 0 || dangCam < 0) {
            return false;
        }
        return dangCam < toiDa;
    }

    // Trả về lý do tiếng Việt nếu không được phép gán đơn; trả null nếu hợp lệ
    public static String lyDoKhongTheGan(String trangThaiShipper, int dangCam, int toiDa) {
        if ("NGHI".equals(trangThaiShipper)) {
            return "Hiện đang ở trạng thái Nghỉ (tắt nhận đơn). Vui lòng chọn Shipper khác!";
        }
        if (toiDa <= 0 || dangCam >= toiDa) {
            return "Đã nhận đủ " + dangCam + "/" + toiDa + " đơn tối đa. Vui lòng chọn Shipper khác!";
        }
        return null;
    }

    // 2. Lọc đơn hàng theo nhóm trọng lượng: NHE (<2kg), VUA (2-5kg), NANG (>5kg), TAT_CA
    public static boolean khopNhomTrongLuong(double trongLuongKg, String nhom) {
        if (trongLuongKg < 0) {
            throw new IllegalArgumentException("Trọng lượng không được âm: " + trongLuongKg);
        }
        if ("NHE".equals(nhom)) {
            return trongLuongKg < 2.0;
        }
        if ("VUA".equals(nhom)) {
            return trongLuongKg >= 2.0 && trongLuongKg <= 5.0;
        }
        if ("NANG".equals(nhom)) {
            return trongLuongKg > 5.0;
        }
        return true; // TAT_CA hoặc null
    }

    // 3. Kiểm tra trạng thái đơn được phép Sửa (donGiao.js: DUOC_SUA)
    public static boolean donDuocPhepSua(String trangThaiDon) {
        return "CHUA_GAN".equals(trangThaiDon)
                || "DA_GAN".equals(trangThaiDon)
                || "CHO_GIAO_LAI".equals(trangThaiDon);
    }

    // 4. Kiểm tra trạng thái đơn được phép Hủy (donGiao.js: CHUA_GAN hoặc DA_GAN)
    public static boolean donDuocPhepHuy(String trangThaiDon) {
        return "CHUA_GAN".equals(trangThaiDon) || "DA_GAN".equals(trangThaiDon);
    }

    // 5. Kiểm tra SĐT Việt Nam hợp lệ (10–11 chữ số, bắt đầu bằng 0)
    public static boolean hopLeSdtVietNam(String sdt) {
        if (sdt == null) return false;
        return sdt.trim().matches("^0\\d{9,10}$");
    }

    // 6. Tính chênh lệch và kết luận đối soát COD
    public static long tinhChenhLechCod(long daNop, long tongCod) {
        if (daNop < 0 || tongCod < 0) {
            throw new IllegalArgumentException("Số tiền COD không được âm");
        }
        return daNop - tongCod;
    }

    public static String ketQuaDoiSoat(long daNop, long tongCod) {
        long chenhLech = tinhChenhLechCod(daNop, tongCod);
        return (chenhLech == 0) ? "DA_KHOP" : "CO_CHENH_LECH";
    }

    // 7. Định dạng tiền VNĐ có dấu chấm ngăn cách (hỗ trợ cả số âm cho chênh lệch COD)
    public static String dinhDangTien(long gia) {
        boolean am = gia < 0;
        String s = String.valueOf(Math.abs(gia));
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            if (i > 0 && (s.length() - i) % 3 == 0) {
                sb.append('.');
            }
            sb.append(s.charAt(i));
        }
        return (am ? "-" : "") + sb + " đ";
    }
}