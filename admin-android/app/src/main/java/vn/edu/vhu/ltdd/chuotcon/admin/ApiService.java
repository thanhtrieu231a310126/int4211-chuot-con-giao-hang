package vn.edu.vhu.ltdd.chuotcon.admin;

import java.util.List;

import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.GET;
import retrofit2.http.Header;
import retrofit2.http.PATCH;
import retrofit2.http.POST;
import retrofit2.http.PUT;
import retrofit2.http.Path;
import retrofit2.http.Query;

public interface ApiService {

    // 1. Đăng nhập
    @POST("auth/dang-nhap")
    Call<DangNhapResponse> dangNhap(@Body DangNhapRequest request);

    // 2. Lấy danh sách đơn hàng
    @GET("don-giao")
    Call<List<DonHangApi>> layDanhSachDon(
            @Header("Authorization") String token,
            @Query("trangThai") String trangThai
    );

    // 3. Lấy danh sách Shipper
    @GET("shipper")
    Call<List<ShipperApi>> layDanhSachShipper(
            @Header("Authorization") String token
    );

    // 4. Gán đơn hàng cho Shipper
    @PATCH("don-giao/{id}/gan-shipper")
    Call<Object> ganShipperChoDon(
            @Header("Authorization") String token,
            @Path("id") int donHangId,
            @Body GanShipperRequest request
    );

    // 5. Cập nhật trạng thái đơn (Giao lại, Hoàn trả, Hủy đơn)
    @PATCH("don-giao/{id}/trang-thai")
    Call<Object> capNhatTrangThaiDon(
            @Header("Authorization") String token,
            @Path("id") int donHangId,
            @Body CapNhatTrangThaiRequest request
    );

    // 6. Lấy danh mục dùng chung (khu vực, trạng thái, lý do thất bại)
    @GET("danh-muc")
    Call<DanhMucResponse> layDanhMuc(@Header("Authorization") String token);

    // 7. Chi tiết đơn kèm lịch sử trạng thái
    @GET("don-giao/{id}")
    Call<DonHangChiTietApi> layChiTietDon(
            @Header("Authorization") String token,
            @Path("id") int donHangId
    );

    // 8. Tạo đơn hàng mới
    @POST("don-giao")
    Call<DonHangApi> taoDon(
            @Header("Authorization") String token,
            @Body TaoSuaDonRequest request
    );

    // 9. Sửa đơn hàng khi shipper chưa lấy hàng
    @PUT("don-giao/{id}")
    Call<DonHangApi> suaDon(
            @Header("Authorization") String token,
            @Path("id") int donHangId,
            @Body TaoSuaDonRequest request
    );

    // 10. Thêm shipper mới kèm tài khoản
    @POST("shipper")
    Call<ShipperApi> themShipper(
            @Header("Authorization") String token,
            @Body ThemShipperRequest request
    );

    // 11. Chi tiết shipper kèm giấy tờ
    @GET("shipper/{id}")
    Call<ShipperChiTietApi> layChiTietShipper(
            @Header("Authorization") String token,
            @Path("id") int shipperId
    );

    // 12. Sửa shipper / đổi trạng thái RANH-BAN-NGHI / đổi giới hạn đơn
    @PUT("shipper/{id}")
    Call<ShipperApi> suaShipper(
            @Header("Authorization") String token,
            @Path("id") int shipperId,
            @Body SuaShipperRequest request
    );

    // 13. Thêm giấy tờ shipper (CCCD, GPLX, DANG_KY_XE)
    @POST("shipper/{id}/giay-to")
    Call<GiayToShipperApi> themGiayTo(
            @Header("Authorization") String token,
            @Path("id") int shipperId,
            @Body ThemGiayToRequest request
    );

    // 14. Danh sách phiếu đối soát COD
    @GET("doi-soat")
    Call<List<PhieuDoiSoatApi>> layDanhSachDoiSoat(
            @Header("Authorization") String token,
            @Query("shipper") Integer shipperId,
            @Query("ngay") String ngay,
            @Query("trangThai") String trangThai
    );

    // 15. Lập phiếu đối soát COD cho shipper trong ngày
    @POST("doi-soat")
    Call<PhieuDoiSoatApi> lapPhieuDoiSoat(
            @Header("Authorization") String token,
            @Body LapPhieuDoiSoatRequest request
    );

    // 16. Xác nhận số tiền shipper thực nộp cho phiếu đối soát
    @POST("doi-soat/{id}/xac-nhan")
    Call<PhieuDoiSoatApi> xacNhanDoiSoat(
            @Header("Authorization") String token,
            @Path("id") int phieuId,
            @Body XacNhanDoiSoatRequest request
    );

    // 17. Báo cáo hiệu suất theo khoảng ngày và khu vực
    @GET("bao-cao/hieu-suat")
    Call<BaoCaoHieuSuatResponse> layBaoCaoHieuSuat(
            @Header("Authorization") String token,
            @Query("tu") String tu,
            @Query("den") String den
    );

    class DangNhapRequest {
        public String email;
        public String matKhau;

        public DangNhapRequest(String email, String matKhau) {
            this.email = email;
            this.matKhau = matKhau;
        }
    }

    class DangNhapResponse {
        public String token;
        public NguoiDung nguoiDung;

        public static class NguoiDung {
            public int id;
            public String hoTen;
            public String vaiTro;
        }
    }

    class DonHangApi {
        public int id;
        public String ma_van_don;
        public String nguoi_gui;
        public String dia_chi_lay;
        public String nguoi_nhan;
        public String sdt_nhan;
        public String dia_chi;
        public Integer khu_vuc_id;
        public String ten_khu_vuc;
        public String phuong_xa;
        public String trong_luong;
        public String tien_cod;
        public String han_giao;
        public String ghi_chu;
        public String trang_thai;
        public Integer shipper_id;
        public String ten_shipper;
    }

    class DonHangChiTietApi extends DonHangApi {
        public String sdt_shipper;
        public List<LichSuTrangThaiApi> lichSu;
    }

    class LichSuTrangThaiApi {
        public int id;
        public String trang_thai;
        public String thoi_diem;
        public String ghi_chu;
        public String anh_url;
        public Integer ly_do_id;
        public String ly_do;
        public Integer nguoi_cap_nhat;
        public String ten_nguoi_cap_nhat;
        public String vai_tro;
    }

    class TaoSuaDonRequest {
        public String nguoiNhan;
        public String sdtNhan;
        public String diaChi;
        public Integer khuVucId;
        public Double trongLuong;
        public Double tienCod;
        public String hanGiao;
        public String nguoiGui;
        public String diaChiLay;
        public String ghiChu;
        public String maVanDon;
    }

    class DanhMucResponse {
        public List<KhuVucApi> khuVuc;
    }

    class KhuVucApi {
        public int id;
        public String ten;
        public String phuong_xa;

        @Override
        public String toString() {
            return (ten != null ? ten : "") + " - " + (phuong_xa != null ? phuong_xa : "");
        }
    }

    class ShipperApi {
        public int id;
        public String ho_ten;
        public String sdt;
        public String email;
        public String bien_so;
        public Integer khu_vuc_phu_trach;
        public String ten_khu_vuc;
        public String phuong_xa;
        public int so_don_toi_da;
        public int so_don_dang_cam;
        public String trang_thai;
    }

    class ShipperChiTietApi extends ShipperApi {
        public List<GiayToShipperApi> giayTo;
    }

    class GiayToShipperApi {
        public int id;
        public String loai;
        public String so_giay_to;
        public String anh_url;
        public String ngay_het_han;
    }

    class ThemShipperRequest {
        public String email;
        public String matKhau;
        public String hoTen;
        public String sdt;
        public String bienSo;
        public int khuVucPhuTrach;
        public Integer soDonToiDa;
    }

    class SuaShipperRequest {
        public String hoTen;
        public String sdt;
        public String bienSo;
        public Integer khuVucPhuTrach;
        public Integer soDonToiDa;
        public String trangThai;
    }

    class ThemGiayToRequest {
        public String loai;
        public String soGiayTo;
        public String ngayHetHan;
    }

    class PhieuDoiSoatApi {
        public int id;
        public int shipper_id;
        public String ngay;
        public String tong_cod;
        public String da_nop;
        public String chenh_lech;
        public String trang_thai;
        public String ten_shipper;
    }

    class LapPhieuDoiSoatRequest {
        public int shipperId;
        public String ngay;

        public LapPhieuDoiSoatRequest(int shipperId, String ngay) {
            this.shipperId = shipperId;
            this.ngay = ngay;
        }
    }

    class XacNhanDoiSoatRequest {
        public double daNop;

        public XacNhanDoiSoatRequest(double daNop) {
            this.daNop = daNop;
        }
    }

    class BaoCaoHieuSuatResponse {
        public String tu;
        public String den;
        public TongHieuSuat tong;
        public List<KhuVucHieuSuat> theoKhuVuc;
    }

    class TongHieuSuat {
        public int tong_don;
        public int thanh_cong;
        public int that_bai;
        public int dang_xu_ly;
        public int tre_hen;
        public double cod_thanh_cong;
        public Integer thoi_gian_tb_phut;
        public Double ty_le_thanh_cong;
    }

    class KhuVucHieuSuat {
        public int khu_vuc_id;
        public String ten_khu_vuc;
        public String phuong_xa;
        public int tong_don;
        public int thanh_cong;
        public int that_bai;
        public int dang_xu_ly;
        public int tre_hen;
        public double cod_thanh_cong;
        public Integer thoi_gian_tb_phut;
        public Double ty_le_thanh_cong;
    }

    class CapNhatTrangThaiRequest {
        public String trangThai;
        public String ghiChu;

        public CapNhatTrangThaiRequest(String trangThai, String ghiChu) {
            this.trangThai = trangThai;
            this.ghiChu = ghiChu;
        }
    }

    class GanShipperRequest {
        public int shipperId;

        public GanShipperRequest(int shipperId) {
            this.shipperId = shipperId;
        }
    }
}