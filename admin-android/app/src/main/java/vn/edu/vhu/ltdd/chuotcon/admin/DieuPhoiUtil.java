package vn.edu.vhu.ltdd.chuotcon.admin;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;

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

    // 8. Định dạng khu vực phụ trách của Shipper khi hiển thị trong danh sách gán đơn
    public static String dinhDangKhuVuc(String tenKhuVuc, String phuongXa) {
        String ten = tenKhuVuc != null ? tenKhuVuc.trim() : "";
        String phuong = phuongXa != null ? phuongXa.trim() : "";
        if (!ten.isEmpty() && !phuong.isEmpty()) {
            return ten + " - " + phuong;
        }
        if (!ten.isEmpty()) return ten;
        if (!phuong.isEmpty()) return phuong;
        return "Chưa rõ khu vực";
    }

    // 9. Phân tích mốc thời gian ISO/PostgreSQL (mặc định UTC hoặc +07:00) sang đối tượng Date
    private static Date docMocThoiGian(String iso) {
        if (iso == null) return null;
        String s = iso.trim();
        if (s.length() < 19) return null;
        try {
            String core = s.substring(0, 19).replace(' ', 'T');
            String tail = s.substring(19);
            SimpleDateFormat in = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US);
            if (tail.contains("+07")) {
                in.setTimeZone(TimeZone.getTimeZone("GMT+7"));
            } else {
                in.setTimeZone(TimeZone.getTimeZone("UTC"));
            }
            return in.parse(core);
        } catch (Exception ignored) {
            return null;
        }
    }

    // Trả về ngày Việt Nam dạng yyyy-MM-dd từ chuỗi han_giao
    public static String layNgayVN(String iso) {
        Date date = docMocThoiGian(iso);
        if (date == null) return null;
        SimpleDateFormat out = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        out.setTimeZone(TimeZone.getTimeZone("GMT+7"));
        return out.format(date);
    }

    // Trả về ngày giờ ngắn dd/MM HH:mm theo giờ Việt Nam để hiển thị trên thẻ đơn
    public static String dinhDangNgayGioNganVN(String iso) {
        Date date = docMocThoiGian(iso);
        if (date == null) return "";
        SimpleDateFormat out = new SimpleDateFormat("dd/MM HH:mm", Locale.US);
        out.setTimeZone(TimeZone.getTimeZone("GMT+7"));
        return out.format(date);
    }

    // Đổi yyyy-MM-dd sang dd/MM/yyyy cho nút chọn ngày
    public static String chuyenNgayHienThi(String yyyyMmDd) {
        if (yyyyMmDd == null || !yyyyMmDd.matches("\\d{4}-\\d{2}-\\d{2}")) return "";
        return yyyyMmDd.substring(8, 10) + "/" + yyyyMmDd.substring(5, 7) + "/" + yyyyMmDd.substring(0, 4);
    }

    // Kiểm tra shipper phụ trách đúng khu vực của đơn (ưu tiên so sánh khu_vuc_id, tránh trùng tên phường khác quận)
    public static boolean khopKhuVuc(Integer donKvId, String donTenKv, String donPhuongXa,
                                     Integer spKvId, String spTenKv, String spPhuongXa) {
        if (donKvId != null && donKvId > 0 && spKvId != null && spKvId > 0) {
            return donKvId.equals(spKvId);
        }
        String dTen = donTenKv != null ? donTenKv.trim() : "";
        String dPhuong = donPhuongXa != null ? donPhuongXa.trim() : "";
        String sTen = spTenKv != null ? spTenKv.trim() : "";
        String sPhuong = spPhuongXa != null ? spPhuongXa.trim() : "";
        if (dPhuong.isEmpty() || sPhuong.isEmpty()) return false;
        if (!dTen.isEmpty() && !sTen.isEmpty()) {
            return dTen.equalsIgnoreCase(sTen) && dPhuong.equalsIgnoreCase(sPhuong);
        }
        return dPhuong.equalsIgnoreCase(sPhuong);
    }
}