-- 1. TRIGGER CHAN SUA/ XOA LICH SU TRANG THAI 
CREATE OR REPLACE FUNCTION fn_chan_sua_xoa_lich_su()
RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'Vi pham BR-05: Bang lich_su_trang_thai chi cho phep them moi (INSERT), khong duoc sua (UPDATE) hoac xoa (DELETE)!';
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_chan_sua_xoa_lich_su ON lich_su_trang_thai;
CREATE TRIGGER trg_chan_sua_xoa_lich_su
BEFORE UPDATE OR DELETE ON lich_su_trang_thai
FOR EACH ROW
EXECUTE FUNCTION fn_chan_sua_xoa_lich_su();


--  TRIGGER CHAN GAN DON VUOT MUC GIOI HAN
-- Chan gan don khi shipper dang nghi (NGHI) hoac so don dang hoat dong
-- da dat / vuot muc so_don_toi_da cua shipper do
CREATE OR REPLACE FUNCTION fn_kiem_tra_tai_shipper()
RETURNS TRIGGER AS $$
DECLARE
  v_so_don_hien_tai INT;
  v_so_don_toi_da INT;
  v_trang_thai_shipper VARCHAR(30);
BEGIN
  -- Chi kiem tra khi don co gan shipper_id moi hoac chuyen sang shipper khac
  IF NEW.shipper_id IS NOT NULL AND (TG_OP = 'INSERT' OR OLD.shipper_id IS DISTINCT FROM NEW.shipper_id) THEN
    SELECT so_don_toi_da, trang_thai 
    INTO v_so_don_toi_da, v_trang_thai_shipper
    FROM shipper 
    WHERE id = NEW.shipper_id;

    -- Kiem tra shipper co dang hoat dong khong
    IF v_trang_thai_shipper = 'NGHI' THEN
      RAISE EXCEPTION 'Vi pham BR-04: Shipper (ID=%) dang trong trang thai NGHI, khong the gan don!', NEW.shipper_id;
    END IF;

    -- Dem so don dang xu ly (chua giao xong hoac huy) cua shipper nay
    SELECT COUNT(*) INTO v_so_don_hien_tai
    FROM don_giao
    WHERE shipper_id = NEW.shipper_id
      AND trang_thai IN ('DA_GAN', 'DA_LAY_HANG', 'DANG_GIAO')
      AND id IS DISTINCT FROM NEW.id;

    IF v_so_don_hien_tai >= v_so_don_toi_da THEN
      RAISE EXCEPTION 'Vi pham BR-04: Shipper (ID=%) da dat gioi han toi da (% / % don dang xu ly)!', 
        NEW.shipper_id, v_so_don_hien_tai, v_so_don_toi_da;
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_kiem_tra_tai_shipper ON don_giao;
CREATE TRIGGER trg_kiem_tra_tai_shipper
BEFORE INSERT OR UPDATE OF shipper_id ON don_giao
FOR EACH ROW
EXECUTE FUNCTION fn_kiem_tra_tai_shipper();


-- TU DONG GHI LICH SU KHI TAO DON HOAC DOI TRANG THAI DON HANG
-- dam bao moi thay doi trang thai o don_giao đều được lưu vết vào lich_su_trang_thai
CREATE OR REPLACE FUNCTION fn_tu_dong_ghi_lich_su_don()
RETURNS TRIGGER AS $$
DECLARE
  v_nguoi_cap_nhat INT;
BEGIN
  -- chi ghi khi tao don moi hoac cot trang_thai thuc su thay doi
  IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND OLD.trang_thai IS DISTINCT FROM NEW.trang_thai) THEN
    -- -- lay nguoi_dung_id tu shipper duoc gan; neu chua gan shipper thi mac dinh lay tai khoan dieu phoi dau tien
    IF NEW.shipper_id IS NOT NULL THEN
      SELECT nguoi_dung_id INTO v_nguoi_cap_nhat FROM shipper WHERE id = NEW.shipper_id;
    END IF;

    IF v_nguoi_cap_nhat IS NULL THEN
      SELECT id INTO v_nguoi_cap_nhat FROM nguoi_dung WHERE vai_tro = 'DIEU_PHOI' ORDER BY id ASC LIMIT 1;
    END IF;

    IF v_nguoi_cap_nhat IS NOT NULL THEN
      INSERT INTO lich_su_trang_thai (don_id, trang_thai, nguoi_cap_nhat, ghi_chu)
      VALUES (
        NEW.id,
        NEW.trang_thai,
        v_nguoi_cap_nhat,
        CASE 
          WHEN TG_OP = 'INSERT' THEN 'Khoi tao don giao moi'
          ELSE 'Cap nhat trang thai tu ' || OLD.trang_thai || ' sang ' || NEW.trang_thai
        END
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_tu_dong_ghi_lich_su_don ON don_giao;
CREATE TRIGGER trg_tu_dong_ghi_lich_su_don
AFTER INSERT OR UPDATE OF trang_thai ON don_giao
FOR EACH ROW
EXECUTE FUNCTION fn_tu_dong_ghi_lich_su_don();