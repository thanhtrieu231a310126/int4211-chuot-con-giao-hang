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
   IF TG_OP = 'UPDATE' AND OLD.trang_thai NOT IN ('CHUA_GAN', 'CHO_GIAO_LAI') THEN
      RAISE EXCEPTION 'Don (ID=%) dang o trang thai %, khong the gan shipper!', NEW.id, OLD.trang_thai;
    END IF;
	
    SELECT so_don_toi_da, trang_thai 
    INTO v_so_don_toi_da, v_trang_thai_shipper
    FROM shipper 
    WHERE id = NEW.shipper_id
	FOR UPDATE;
	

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


