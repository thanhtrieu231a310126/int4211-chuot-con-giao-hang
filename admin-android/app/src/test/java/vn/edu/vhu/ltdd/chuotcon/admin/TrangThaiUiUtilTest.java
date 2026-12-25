package vn.edu.vhu.ltdd.chuotcon.admin;

import org.junit.Test;
import static org.junit.Assert.*;

public class TrangThaiUiUtilTest {

    @Test
    public void donHang_tatCa9TrangThai_coNhanVaMauHopLe() {
        String[] trangThais = {
                "CHUA_GAN", "CHO_GIAO_LAI", "DA_GAN", "DA_LAY_HANG",
                "DANG_GIAO", "THANH_CONG", "THAT_BAI", "DA_HOAN_TRA", "DA_HUY"
        };
        for (String tt : trangThais) {
            TrangThaiUiUtil.MauTrangThai info = TrangThaiUiUtil.layThongTinDonHang(tt);
            assertNotNull(info.nhan);
            assertFalse(info.nhan.trim().isEmpty());
            assertTrue(info.mauNenRes != 0);
            assertTrue(info.mauChuRes != 0);
        }
    }

    @Test
    public void donHang_macDinhVaDaLayHang_dungTokenNhatQuan() {
        assertEquals("Chưa gán", TrangThaiUiUtil.layThongTinDonHang(null).nhan);
        assertEquals(R.color.status_da_lay_hang_bg,
                TrangThaiUiUtil.layThongTinDonHang("DA_LAY_HANG").mauNenRes);
        assertEquals(R.color.status_da_lay_hang_text,
                TrangThaiUiUtil.layThongTinDonHang("DA_LAY_HANG").mauChuRes);
    }

    @Test
    public void shipper_3TrangThai_dungNhanVaMau() {
        assertEquals("Rảnh", TrangThaiUiUtil.layThongTinShipper("RANH").nhan);
        assertEquals("Bận", TrangThaiUiUtil.layThongTinShipper("BAN").nhan);
        assertEquals("Nghỉ", TrangThaiUiUtil.layThongTinShipper("NGHI").nhan);
    }
}
