package vn.edu.vhu.ltdd.chuotcon.admin;

import org.junit.Test;
import static org.junit.Assert.*;

public class DieuPhoiUtilTest {

    @Test
    public void ganDon_shipperRanhConCho_choPhep() {
        assertTrue(DieuPhoiUtil.duocPhepGanDon("RANH", 1, 5));
        assertNull(DieuPhoiUtil.lyDoKhongTheGan("RANH", 1, 5));
    }

    @Test
    public void ganDon_shipperNghi_chan() {
        assertFalse(DieuPhoiUtil.duocPhepGanDon("NGHI", 0, 5));
        assertNotNull(DieuPhoiUtil.lyDoKhongTheGan("NGHI", 0, 5));
    }

    @Test
    public void ganDon_shipperDayDonBienBangToiDa_chan() {
        assertFalse(DieuPhoiUtil.duocPhepGanDon("RANH", 2, 2));
        assertFalse(DieuPhoiUtil.duocPhepGanDon("BAN", 6, 5));
    }

    @Test
    public void trongLuong_nhomNhe_duoi2Kg() {
        assertTrue(DieuPhoiUtil.khopNhomTrongLuong(1.9, "NHE"));
        assertFalse(DieuPhoiUtil.khopNhomTrongLuong(2.0, "NHE")); // Biên 2.0kg thuộc nhóm VUA
    }

    @Test
    public void trongLuong_nhomVua_bien2Va5Kg() {
        assertTrue(DieuPhoiUtil.khopNhomTrongLuong(2.0, "VUA"));
        assertTrue(DieuPhoiUtil.khopNhomTrongLuong(5.0, "VUA"));
        assertFalse(DieuPhoiUtil.khopNhomTrongLuong(5.1, "VUA"));
    }

    @Test
    public void trongLuong_nhomNang_tren5Kg() {
        assertTrue(DieuPhoiUtil.khopNhomTrongLuong(5.1, "NANG"));
        assertFalse(DieuPhoiUtil.khopNhomTrongLuong(5.0, "NANG"));
    }

    @Test
    public void trongLuong_am_nemNgoaiLe() {
        assertThrows(IllegalArgumentException.class,
                () -> DieuPhoiUtil.khopNhomTrongLuong(-0.5, "NHE"));
    }

    @Test
    public void trangThaiSuaDon_dungQuyTac() {
        assertTrue(DieuPhoiUtil.donDuocPhepSua("CHUA_GAN"));
        assertTrue(DieuPhoiUtil.donDuocPhepSua("DA_GAN"));
        assertTrue(DieuPhoiUtil.donDuocPhepSua("CHO_GIAO_LAI"));
        assertFalse(DieuPhoiUtil.donDuocPhepSua("DA_LAY_HANG"));
        assertFalse(DieuPhoiUtil.donDuocPhepSua("THANH_CONG"));
    }

    @Test
    public void trangThaiHuyDon_dungQuyTac() {
        assertTrue(DieuPhoiUtil.donDuocPhepHuy("CHUA_GAN"));
        assertTrue(DieuPhoiUtil.donDuocPhepHuy("DA_GAN"));
        assertFalse(DieuPhoiUtil.donDuocPhepHuy("DA_LAY_HANG"));
        assertFalse(DieuPhoiUtil.donDuocPhepHuy("THAT_BAI"));
    }

    @Test
    public void sdtVietNam_hopLe10Hoac11So() {
        assertTrue(DieuPhoiUtil.hopLeSdtVietNam("0901234567"));
        assertTrue(DieuPhoiUtil.hopLeSdtVietNam("01234567890"));
    }

    @Test
    public void sdtVietNam_saiDinhDang_traFalse() {
        assertFalse(DieuPhoiUtil.hopLeSdtVietNam(null));
        assertFalse(DieuPhoiUtil.hopLeSdtVietNam("84901234567"));
        assertFalse(DieuPhoiUtil.hopLeSdtVietNam("090123"));
    }

    @Test
    public void doiSoatCod_nopDu_daKhop() {
        assertEquals(0L, DieuPhoiUtil.tinhChenhLechCod(665000, 665000));
        assertEquals("DA_KHOP", DieuPhoiUtil.ketQuaDoiSoat(665000, 665000));
    }

    @Test
    public void doiSoatCod_nopThieuHoacAm_dung() {
        assertEquals(-50000L, DieuPhoiUtil.tinhChenhLechCod(250000, 300000));
        assertEquals("CO_CHENH_LECH", DieuPhoiUtil.ketQuaDoiSoat(250000, 300000));
        assertThrows(IllegalArgumentException.class,
                () -> DieuPhoiUtil.tinhChenhLechCod(-1000, 50000));
    }

    @Test
    public void dinhDangTien_soDuongVaSoAm() {
        assertEquals("0 đ", DieuPhoiUtil.dinhDangTien(0));
        assertEquals("150.000 đ", DieuPhoiUtil.dinhDangTien(150000));
        assertEquals("-50.000 đ", DieuPhoiUtil.dinhDangTien(-50000));
    }

    @Test
    public void dinhDangKhuVuc_duHoacThieu_hopLe() {
        assertEquals("Quận 1 - Phường Bến Thành", DieuPhoiUtil.dinhDangKhuVuc("Quận 1", "Phường Bến Thành"));
        assertEquals("Quận 1", DieuPhoiUtil.dinhDangKhuVuc("Quận 1", ""));
        assertEquals("Chưa rõ khu vực", DieuPhoiUtil.dinhDangKhuVuc(null, "  "));
    }

    @Test
    public void layNgayVN_doiUtcVaOffsetSangGioVN() {
        // 2026-11-26T18:30:00.000Z (UTC) = 2026-11-27 01:30:00 GMT+7 -> ngày 2026-11-27
        assertEquals("2026-11-27", DieuPhoiUtil.layNgayVN("2026-11-26T18:30:00.000Z"));
        assertEquals("27/11 01:30", DieuPhoiUtil.dinhDangNgayGioNganVN("2026-11-26T18:30:00.000Z"));
        assertEquals("2026-11-26", DieuPhoiUtil.layNgayVN("2026-11-26T09:15:00+07:00"));
        assertEquals("26/11/2026", DieuPhoiUtil.chuyenNgayHienThi("2026-11-26"));
        assertNull(DieuPhoiUtil.layNgayVN(null));
    }

    @Test
    public void khopKhuVuc_trungTenPhuongKhacQuan_khongGopNhau() {
        assertFalse(DieuPhoiUtil.khopKhuVuc(7, "Quận Phú Nhuận", "Phường 2", 4, "Quận 3", "Phường 2"));
        assertTrue(DieuPhoiUtil.khopKhuVuc(7, "Quận Phú Nhuận", "Phường 2", 7, "Quận Phú Nhuận", "Phường 2"));
        assertFalse(DieuPhoiUtil.khopKhuVuc(null, "Quận Phú Nhuận", "Phường 2", null, "Quận 3", "Phường 2"));
    }
}