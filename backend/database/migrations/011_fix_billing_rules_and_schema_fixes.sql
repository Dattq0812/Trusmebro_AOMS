-- ============================================================
-- 1. Sửa typo tên bảng PDF hợp đồng + vá lỗ hổng trigger 2 bước
-- ============================================================
DO $$
BEGIN
    IF to_regclass('public.hop_don_tai_lieu') IS NULL
       AND to_regclass('public.hop_dong_tai_lieu') IS NULL THEN
        RAISE EXCEPTION 'Khong tim thay bang tai lieu hop dong';
    END IF;
    IF to_regclass('public.hop_don_tai_lieu') IS NOT NULL
       AND to_regclass('public.hop_dong_tai_lieu') IS NOT NULL THEN
        RAISE EXCEPTION 'Ca hai bang hop_don_tai_lieu va hop_dong_tai_lieu cung ton tai';
    END IF;
    IF to_regclass('public.hop_don_tai_lieu') IS NOT NULL
       AND to_regclass('public.hop_dong_tai_lieu') IS NULL THEN
        ALTER TABLE hop_don_tai_lieu RENAME TO hop_dong_tai_lieu;
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hop_dong_tai_lieu_sha256') THEN
        ALTER TABLE hop_dong_tai_lieu
            ADD CONSTRAINT chk_hop_dong_tai_lieu_sha256
            CHECK (sha256 ~ '^[0-9a-fA-F]{64}$');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hop_dong_tai_lieu_size_match') THEN
        ALTER TABLE hop_dong_tai_lieu
            ADD CONSTRAINT chk_hop_dong_tai_lieu_size_match
            CHECK (file_size = octet_length(pdf_data));
    END IF;
END $$;

CREATE OR REPLACE FUNCTION prevent_confirmed_contract_pdf_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.chu_so_huu_xac_nhan_luc IS NOT NULL
           OR NEW.nguoi_thue_xac_nhan_luc IS NOT NULL THEN
            RAISE EXCEPTION 'Contract PDF confirmations must be recorded after upload';
        END IF;
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        IF OLD.chu_so_huu_xac_nhan_luc IS NOT NULL
           OR OLD.nguoi_thue_xac_nhan_luc IS NOT NULL THEN
            RAISE EXCEPTION 'Confirmed contract PDF cannot be deleted';
        END IF;
        RETURN OLD;
    END IF;

    IF OLD.chu_so_huu_xac_nhan_luc IS NOT NULL
       OR OLD.nguoi_thue_xac_nhan_luc IS NOT NULL
       OR NEW.chu_so_huu_xac_nhan_luc IS NOT NULL
       OR NEW.nguoi_thue_xac_nhan_luc IS NOT NULL THEN
        IF NEW.hop_dong_id IS DISTINCT FROM OLD.hop_dong_id
           OR NEW.pdf_data IS DISTINCT FROM OLD.pdf_data
           OR NEW.sha256 IS DISTINCT FROM OLD.sha256
           OR NEW.file_size IS DISTINCT FROM OLD.file_size
           OR NEW.tai_len_boi IS DISTINCT FROM OLD.tai_len_boi
           OR NEW.tai_len_luc IS DISTINCT FROM OLD.tai_len_luc THEN
            RAISE EXCEPTION 'Confirmed contract PDF content and metadata are immutable';
        END IF;
    END IF;

    IF OLD.chu_so_huu_xac_nhan_luc IS NOT NULL
       AND (NEW.chu_so_huu_xac_nhan_luc IS DISTINCT FROM OLD.chu_so_huu_xac_nhan_luc
            OR NEW.chu_so_huu_xac_nhan_boi IS DISTINCT FROM OLD.chu_so_huu_xac_nhan_boi) THEN
        RAISE EXCEPTION 'Owner confirmation cannot be altered or reverted';
    END IF;

    IF OLD.nguoi_thue_xac_nhan_luc IS NOT NULL
       AND (NEW.nguoi_thue_xac_nhan_luc IS DISTINCT FROM OLD.nguoi_thue_xac_nhan_luc
            OR NEW.nguoi_thue_xac_nhan_boi IS DISTINCT FROM OLD.nguoi_thue_xac_nhan_boi) THEN
        RAISE EXCEPTION 'Tenant confirmation cannot be altered or reverted';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_immutable_confirmed_contract_pdf ON hop_dong_tai_lieu;
CREATE TRIGGER trg_immutable_confirmed_contract_pdf
BEFORE INSERT OR UPDATE OR DELETE ON hop_dong_tai_lieu
FOR EACH ROW
EXECUTE FUNCTION prevent_confirmed_contract_pdf_changes();

-- ============================================================
-- 2. Siết khóa ngoại, NOT NULL, email lowercase, trùng hợp đồng
--    và thông báo CAN_HO
-- ============================================================
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM thanh_toan
        WHERE trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
        GROUP BY hoa_don_id HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Du lieu thanh_toan co nhieu giao dich dang hieu luc tren cung hoa don';
    END IF;
    IF EXISTS (
        SELECT 1
        FROM thanh_toan t
        JOIN hoa_don_phi h ON h.id = t.hoa_don_id
        WHERE t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
          AND (t.so_tien IS DISTINCT FROM h.tong_tien OR h.tong_tien <= 0)
    ) THEN
        RAISE EXCEPTION 'Giao dich dang hieu luc co so_tien khong bang tong_tien hoa don';
    END IF;

    IF EXISTS (
        SELECT 1 FROM hop_dong_thue a
        JOIN hop_dong_thue b
          ON a.can_ho_id = b.can_ho_id AND a.id < b.id
         AND daterange(a.ngay_bat_dau, a.ngay_ket_thuc, '[]')
             && daterange(b.ngay_bat_dau, b.ngay_ket_thuc, '[]')
        WHERE a.trang_thai = 'DA_KY' AND b.trang_thai = 'DA_KY'
    ) THEN
        RAISE EXCEPTION 'Du lieu hop_dong_thue co hop dong DA_KY bi chong lan ngay tren cung can ho';
    END IF;

    IF EXISTS (SELECT 1 FROM cu_dan WHERE nguoi_dung_id IS NULL OR can_ho_id IS NULL)
       OR EXISTS (SELECT 1 FROM khoan_phi WHERE toa_nha_id IS NULL)
       OR EXISTS (SELECT 1 FROM chi_tiet_hoa_don WHERE hoa_don_id IS NULL) THEN
        RAISE EXCEPTION 'Du lieu cu_dan, khoan_phi hoac chi_tiet_hoa_don con NULL tai cot bat buoc';
    END IF;

    IF EXISTS (
        SELECT 1 FROM thong_bao
        WHERE pham_vi = 'CAN_HO' AND toa_nha_id IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Thong bao pham vi CAN_HO dang co toa_nha_id';
    END IF;

    IF EXISTS (
        SELECT 1 FROM nguoi_dung
        GROUP BY LOWER(email) HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Email khong phan biet hoa thuong bi trung lap';
    END IF;
END $$;
DO $$
DECLARE
    v_con RECORD;
BEGIN
    -- Đổi FK chi_tiet_hoa_don.khoan_phi_id sang ON DELETE RESTRICT
    FOR v_con IN
        SELECT c.conname
        FROM pg_constraint c
        JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
        WHERE c.conrelid = 'chi_tiet_hoa_don'::regclass
          AND c.contype = 'f'
          AND array_length(c.conkey, 1) = 1
          AND a.attname = 'khoan_phi_id'
    LOOP
        EXECUTE format('ALTER TABLE chi_tiet_hoa_don DROP CONSTRAINT %I', v_con.conname);
    END LOOP;

    -- Đổi FK thanh_toan.hoa_don_id sang ON DELETE RESTRICT
    FOR v_con IN
        SELECT c.conname
        FROM pg_constraint c
        JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
        WHERE c.conrelid = 'thanh_toan'::regclass
          AND c.contype = 'f'
          AND array_length(c.conkey, 1) = 1
          AND a.attname = 'hoa_don_id'
    LOOP
        EXECUTE format('ALTER TABLE thanh_toan DROP CONSTRAINT %I', v_con.conname);
    END LOOP;
END $$;

ALTER TABLE chi_tiet_hoa_don
    ADD CONSTRAINT fk_chi_tiet_hoa_don_khoan_phi
        FOREIGN KEY (khoan_phi_id) REFERENCES khoan_phi(id) ON DELETE RESTRICT;

ALTER TABLE thanh_toan
    ADD CONSTRAINT fk_thanh_toan_hoa_don
        FOREIGN KEY (hoa_don_id) REFERENCES hoa_don_phi(id) ON DELETE RESTRICT;

ALTER TABLE cu_dan
    ALTER COLUMN nguoi_dung_id SET NOT NULL,
    ALTER COLUMN can_ho_id SET NOT NULL;

ALTER TABLE khoan_phi
    ALTER COLUMN toa_nha_id SET NOT NULL;

ALTER TABLE chi_tiet_hoa_don
    ALTER COLUMN hoa_don_id SET NOT NULL;

DROP INDEX IF EXISTS idx_hoa_don_phi_can_ho_thang;

CREATE UNIQUE INDEX IF NOT EXISTS uq_nguoi_dung_email_lower
    ON nguoi_dung (LOWER(email));

CREATE EXTENSION IF NOT EXISTS btree_gist;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ex_hop_dong_thue_no_overlap') THEN
        ALTER TABLE hop_dong_thue
            ADD CONSTRAINT ex_hop_dong_thue_no_overlap
            EXCLUDE USING gist (
                can_ho_id WITH =,
                daterange(ngay_bat_dau, ngay_ket_thuc, '[]') WITH &&
            )
            WHERE (trang_thai = 'DA_KY');
    END IF;
END $$;

DO $$
DECLARE
    v_con RECORD;
BEGIN
    FOR v_con IN
        SELECT c.conname
        FROM pg_constraint c
        WHERE c.conrelid = 'thong_bao'::regclass
          AND c.contype = 'c'
          AND pg_get_constraintdef(c.oid) LIKE '%pham_vi%'
          AND pg_get_constraintdef(c.oid) LIKE '%can_ho_id%'
    LOOP
        EXECUTE format('ALTER TABLE thong_bao DROP CONSTRAINT %I', v_con.conname);
    END LOOP;
END $$;

ALTER TABLE thong_bao
    ADD CONSTRAINT chk_thong_bao_pham_vi CHECK (
        (pham_vi = 'TOAN_KHU' AND toa_nha_id IS NULL AND can_ho_id IS NULL)
        OR (pham_vi = 'TOA_NHA' AND toa_nha_id IS NOT NULL AND can_ho_id IS NULL)
        OR (pham_vi = 'CAN_HO' AND toa_nha_id IS NULL AND can_ho_id IS NOT NULL)
    );

-- ============================================================
-- 3. Bổ sung hoa_don_phi.ngay_phat_hanh + đồng bộ cảnh báo & CHECK
-- ============================================================
ALTER TABLE hoa_don_phi
    ADD COLUMN IF NOT EXISTS ngay_phat_hanh DATE;

-- Backfill an toàn từ hop_dong_thue.ngay_phat_hanh (1..28) hoặc ngày 1 của tháng
WITH src AS (
    SELECT h.id, h.han_nop, h.thang, hd.ngay_phat_hanh AS hd_day
    FROM hoa_don_phi h
    LEFT JOIN hop_dong_thue hd ON hd.id = h.hop_dong_id
    WHERE h.ngay_phat_hanh IS NULL
      AND h.thang ~ '^\d{4}-(0[1-9]|1[0-2])$'
)
UPDATE hoa_don_phi h
SET ngay_phat_hanh = CASE
    WHEN src.hd_day IS NOT NULL THEN
        CASE
            WHEN MAKE_DATE(
                SPLIT_PART(src.thang, '-', 1)::int,
                SPLIT_PART(src.thang, '-', 2)::int,
                src.hd_day
            ) <= src.han_nop
            THEN MAKE_DATE(
                SPLIT_PART(src.thang, '-', 1)::int,
                SPLIT_PART(src.thang, '-', 2)::int,
                src.hd_day
            )
            ELSE LEAST(
                (MAKE_DATE(
                    SPLIT_PART(src.thang, '-', 1)::int,
                    SPLIT_PART(src.thang, '-', 2)::int,
                    src.hd_day
                ) - INTERVAL '1 month')::date,
                src.han_nop
            )
        END
    ELSE LEAST(
        MAKE_DATE(
            SPLIT_PART(src.thang, '-', 1)::int,
            SPLIT_PART(src.thang, '-', 2)::int,
            1
        ),
        src.han_nop
    )
END
FROM src
WHERE h.id = src.id;

UPDATE hoa_don_phi
SET ngay_phat_hanh = han_nop
WHERE ngay_phat_hanh IS NULL;

ALTER TABLE hoa_don_phi
    ALTER COLUMN ngay_phat_hanh
        SET DEFAULT ((NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date),
    ALTER COLUMN ngay_phat_hanh SET NOT NULL;

-- Mở rộng CHECK trạng thái để hỗ trợ CHO_XAC_NHAN (ví dụ tiền mặt chờ xác nhận)
DO $$
DECLARE
    v_con RECORD;
BEGIN
    FOR v_con IN
        SELECT c.conname
        FROM pg_constraint c
        WHERE c.conrelid = 'hoa_don_phi'::regclass
          AND c.contype = 'c'
          AND pg_get_constraintdef(c.oid) LIKE '%trang_thai%'
    LOOP
        EXECUTE format('ALTER TABLE hoa_don_phi DROP CONSTRAINT %I', v_con.conname);
    END LOOP;

    FOR v_con IN
        SELECT c.conname
        FROM pg_constraint c
        WHERE c.conrelid = 'thanh_toan'::regclass
          AND c.contype = 'c'
          AND pg_get_constraintdef(c.oid) LIKE '%trang_thai%'
    LOOP
        EXECUTE format('ALTER TABLE thanh_toan DROP CONSTRAINT %I', v_con.conname);
    END LOOP;
END $$;

ALTER TABLE hoa_don_phi
    ADD CONSTRAINT chk_hoa_don_phi_trang_thai
        CHECK (trang_thai IN (
            'CHUA_THANH_TOAN',
            'CHO_DUYET',
            'CHO_XAC_NHAN',
            'DA_THANH_TOAN',
            'QUA_HAN'
        ));

ALTER TABLE thanh_toan
    ADD CONSTRAINT chk_thanh_toan_trang_thai
        CHECK (trang_thai IN (
            'CHO_DUYET',
            'CHO_XAC_NHAN',
            'DA_DUYET',
            'TU_CHOI',
            'THAT_BAI'
        ));

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hoa_don_phi_thang_fmt') THEN
        ALTER TABLE hoa_don_phi
            ADD CONSTRAINT chk_hoa_don_phi_thang_fmt
            CHECK (thang ~ '^\d{4}-(0[1-9]|1[0-2])$');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hoa_don_phi_tong_tien_nonneg') THEN
        ALTER TABLE hoa_don_phi
            ADD CONSTRAINT chk_hoa_don_phi_tong_tien_nonneg
            CHECK (tong_tien >= 0);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hoa_don_phi_han_nop_ge_phat_hanh') THEN
        ALTER TABLE hoa_don_phi
            ADD CONSTRAINT chk_hoa_don_phi_han_nop_ge_phat_hanh
            CHECK (han_nop >= ngay_phat_hanh);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_hoa_don_phi_canh_bao_sync') THEN
        ALTER TABLE hoa_don_phi
            ADD CONSTRAINT chk_hoa_don_phi_canh_bao_sync CHECK (
                (cap_canh_bao = 0 AND ma_canh_bao IS NULL AND so_tien_phat = 0)
                OR (cap_canh_bao = 0 AND ma_canh_bao = 'NHAC_QUA_HAN' AND so_tien_phat = 0)
                OR (cap_canh_bao = 1 AND ma_canh_bao = 'CANH_BAO_1')
                OR (cap_canh_bao = 2 AND ma_canh_bao = 'CANH_BAO_2')
                OR (cap_canh_bao = 3 AND ma_canh_bao = 'CANH_BAO_CUOI')
            );
    END IF;
END $$;

-- ============================================================
-- 4. Khóa thanh toán 1 lần mỗi hóa đơn + đồng bộ dữ liệu cũ
-- ============================================================
-- Nếu muốn khóa cứng 1 dòng thanh_toan duy nhất (kể cả sau TU_CHOI/THAT_BAI),
-- bỏ mệnh đề WHERE ở index dưới đây.
CREATE UNIQUE INDEX IF NOT EXISTS uq_thanh_toan_one_active_per_invoice
    ON thanh_toan (hoa_don_id)
    WHERE trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET');

-- Đồng bộ lại trạng thái hoa_don_phi cũ theo giao dịch thanh_toan đang hiệu lực
UPDATE hoa_don_phi h
SET trang_thai = CASE
    WHEN t.trang_thai = 'DA_DUYET' THEN 'DA_THANH_TOAN'
    ELSE t.trang_thai
END
FROM thanh_toan t
WHERE t.hoa_don_id = h.id
  AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
  AND h.trang_thai IS DISTINCT FROM CASE
      WHEN t.trang_thai = 'DA_DUYET' THEN 'DA_THANH_TOAN'
      ELSE t.trang_thai
  END;

UPDATE hoa_don_phi h
SET trang_thai = CASE
    WHEN (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date > h.ngay_phat_hanh + 15
        THEN 'QUA_HAN'
    ELSE 'CHUA_THANH_TOAN'
END
WHERE h.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN')
  AND NOT EXISTS (
      SELECT 1
      FROM thanh_toan t
      WHERE t.hoa_don_id = h.id
        AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
  );

-- ============================================================
-- 5. Trigger khóa thanh toán, chống sửa tiền/chi tiết khi đã khóa
--    và đối soát biên lai
-- ============================================================
CREATE OR REPLACE FUNCTION set_cap_nhat_luc()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.cap_nhat_luc := NOW();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_thanh_toan_cap_nhat_luc ON thanh_toan;
CREATE TRIGGER trg_thanh_toan_cap_nhat_luc
BEFORE UPDATE ON thanh_toan
FOR EACH ROW
EXECUTE FUNCTION set_cap_nhat_luc();

DROP TRIGGER IF EXISTS trg_su_co_cap_nhat_luc ON su_co;
CREATE TRIGGER trg_su_co_cap_nhat_luc
BEFORE UPDATE ON su_co
FOR EACH ROW
EXECUTE FUNCTION set_cap_nhat_luc();

-- 5a. Chặn thanh toán thứ 2, sai số tiền, xóa hoặc mở lại giao dịch đã khóa
CREATE OR REPLACE FUNCTION guard_thanh_toan_lock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_inv hoa_don_phi%ROWTYPE;
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET') THEN
            RAISE EXCEPTION 'Khong the xoa giao dich thanh toan dang khoa (id=%, trang_thai=%)',
                OLD.id, OLD.trang_thai;
        END IF;
        RETURN OLD;
    END IF;

    IF TG_OP = 'INSERT' THEN
        -- Khóa dòng hoa_don_phi để chống 2 request tạo thanh toán đồng thời
        SELECT * INTO v_inv
        FROM hoa_don_phi
        WHERE id = NEW.hoa_don_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Hoa don khong ton tai (id=%)', NEW.hoa_don_id;
        END IF;

        IF v_inv.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_THANH_TOAN') THEN
            RAISE EXCEPTION 'Hoa don % dang bi khoa thanh toan (trang_thai=%)',
                NEW.hoa_don_id, v_inv.trang_thai;
        END IF;

        IF v_inv.tong_tien <= 0 THEN
            RAISE EXCEPTION 'Hoa don % co tong_tien <= 0, khong the thanh toan', NEW.hoa_don_id;
        END IF;

        IF NEW.so_tien <> v_inv.tong_tien THEN
            RAISE EXCEPTION 'Chi nhan thanh toan 1 lan du so tien (% <> %)',
                NEW.so_tien, v_inv.tong_tien;
        END IF;

        RETURN NEW;
    END IF;

    -- TG_OP = 'UPDATE'
    SELECT * INTO v_inv
    FROM hoa_don_phi
    WHERE id = OLD.hoa_don_id
    FOR UPDATE;

    IF NEW.hoa_don_id IS DISTINCT FROM OLD.hoa_don_id
       OR NEW.nguoi_dung_id IS DISTINCT FROM OLD.nguoi_dung_id
       OR NEW.so_tien IS DISTINCT FROM OLD.so_tien
       OR NEW.phuong_thuc IS DISTINCT FROM OLD.phuong_thuc
       OR NEW.ma_giao_dich IS DISTINCT FROM OLD.ma_giao_dich
       OR NEW.tao_luc IS DISTINCT FROM OLD.tao_luc THEN
        RAISE EXCEPTION 'Khong duoc sua thong tin goc cua giao dich thanh toan (id=%)', OLD.id;
    END IF;

    IF OLD.trang_thai = 'DA_DUYET' AND NEW.trang_thai IS DISTINCT FROM OLD.trang_thai THEN
        RAISE EXCEPTION 'Giao dich da duyet (id=%) khong the thay doi trang thai', OLD.id;
    END IF;

    IF OLD.trang_thai IN ('TU_CHOI', 'THAT_BAI')
       AND NEW.trang_thai IS DISTINCT FROM OLD.trang_thai THEN
        RAISE EXCEPTION 'Giao dich da dong (% - id=%) khong the mo lai; hay tao giao dich moi',
            OLD.trang_thai, OLD.id;
    END IF;

    -- Cho phép CHO_DUYET -> CHO_XAC_NHAN | DA_DUYET | TU_CHOI | THAT_BAI
    -- và CHO_XAC_NHAN -> DA_DUYET | TU_CHOI | THAT_BAI (không tự lùi CHO_XAC_NHAN -> CHO_DUYET)
    IF OLD.trang_thai = 'CHO_XAC_NHAN' AND NEW.trang_thai = 'CHO_DUYET' THEN
        RAISE EXCEPTION 'Khong duoc ha trang thai tu CHO_XAC_NHAN ve CHO_DUYET (id=%)', OLD.id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_thanh_toan_guard_lock ON thanh_toan;
CREATE TRIGGER trg_thanh_toan_guard_lock
BEFORE INSERT OR UPDATE OR DELETE ON thanh_toan
FOR EACH ROW
EXECUTE FUNCTION guard_thanh_toan_lock();

-- 5b. Đồng bộ hoa_don_phi.trang_thai ngay khi thanh_toan được tạo hoặc đổi trạng thái
CREATE OR REPLACE FUNCTION sync_invoice_status_from_payment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN') THEN
        UPDATE hoa_don_phi
        SET trang_thai = NEW.trang_thai
        WHERE id = NEW.hoa_don_id
          AND trang_thai IS DISTINCT FROM NEW.trang_thai;

    ELSIF NEW.trang_thai = 'DA_DUYET' THEN
        UPDATE hoa_don_phi
        SET trang_thai = 'DA_THANH_TOAN'
        WHERE id = NEW.hoa_don_id
          AND trang_thai IS DISTINCT FROM 'DA_THANH_TOAN';

    ELSIF TG_OP = 'UPDATE'
          AND OLD.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN')
          AND NEW.trang_thai IN ('TU_CHOI', 'THAT_BAI') THEN
        -- Chỉ mở khóa nếu không còn giao dịch hiệu lực nào khác
        UPDATE hoa_don_phi
        SET trang_thai = CASE
            WHEN (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date > ngay_phat_hanh + 15 THEN 'QUA_HAN'
            ELSE 'CHUA_THANH_TOAN'
        END
        WHERE id = NEW.hoa_don_id
          AND NOT EXISTS (
              SELECT 1
              FROM thanh_toan t
              WHERE t.hoa_don_id = NEW.hoa_don_id
                AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
          );
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_thanh_toan_sync_invoice ON thanh_toan;
CREATE TRIGGER trg_thanh_toan_sync_invoice
AFTER INSERT OR UPDATE OF trang_thai ON thanh_toan
FOR EACH ROW
EXECUTE FUNCTION sync_invoice_status_from_payment();

-- 5c. Bảo vệ hoa_don_phi khi đang bị khóa (kể cả thanh toán tiền mặt chờ duyệt/xác nhận)
CREATE OR REPLACE FUNCTION guard_hoa_don_phi_lock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_active_tt VARCHAR(20);
    v_expected_status VARCHAR(50);
BEGIN
    SELECT t.trang_thai INTO v_active_tt
    FROM thanh_toan t
    WHERE t.hoa_don_id = OLD.id
      AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
    LIMIT 1;

    -- Đóng băng tiền, ngày và thông tin cảnh báo khi đã thanh toán hoặc đang chờ duyệt/xác nhận
    IF OLD.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_THANH_TOAN')
       OR v_active_tt IS NOT NULL THEN
        IF NEW.can_ho_id IS DISTINCT FROM OLD.can_ho_id
           OR NEW.thang IS DISTINCT FROM OLD.thang
           OR NEW.ngay_phat_hanh IS DISTINCT FROM OLD.ngay_phat_hanh
           OR NEW.han_nop IS DISTINCT FROM OLD.han_nop
           OR NEW.tong_tien IS DISTINCT FROM OLD.tong_tien
           OR NEW.cap_canh_bao IS DISTINCT FROM OLD.cap_canh_bao
           OR NEW.ma_canh_bao IS DISTINCT FROM OLD.ma_canh_bao
           OR NEW.so_tien_phat IS DISTINCT FROM OLD.so_tien_phat THEN
            RAISE EXCEPTION 'Hoa don % dang bi khoa thanh toan; khong duoc sua so tien, ngay hoac phu thu',
                OLD.id;
        END IF;
    END IF;

    -- Khóa bất biến hóa đơn đã thanh toán
    IF OLD.trang_thai = 'DA_THANH_TOAN'
       AND NEW.trang_thai IS DISTINCT FROM OLD.trang_thai THEN
        RAISE EXCEPTION 'Hoa don % da thanh toan va khong the doi trang thai', OLD.id;
    END IF;

    -- Chặn mở khóa thủ công hoặc chuyển QUA_HAN khi đang có giao dịch hiệu lực (kể cả tiền mặt)
    IF v_active_tt IS NOT NULL THEN
        v_expected_status := CASE
            WHEN v_active_tt = 'DA_DUYET' THEN 'DA_THANH_TOAN'
            ELSE v_active_tt
        END;
        IF NEW.trang_thai IS DISTINCT FROM v_expected_status THEN
            RAISE EXCEPTION 'Hoa don % dang co thanh toan % nen phai giu trang thai %',
                OLD.id, v_active_tt, v_expected_status;
        END IF;
    ELSIF NEW.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_THANH_TOAN') THEN
        RAISE EXCEPTION 'Khong the dat trang_thai=% cho hoa don % khi khong co giao dich thanh toan tuong ung',
            NEW.trang_thai, OLD.id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_hoa_don_phi_guard_lock ON hoa_don_phi;
CREATE TRIGGER trg_hoa_don_phi_guard_lock
BEFORE UPDATE ON hoa_don_phi
FOR EACH ROW
EXECUTE FUNCTION guard_hoa_don_phi_lock();

-- 5d. Đóng băng chi_tiet_hoa_don khi hóa đơn cha đang khóa
CREATE OR REPLACE FUNCTION guard_chi_tiet_hoa_don_lock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(50);
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        SELECT trang_thai INTO v_status
        FROM hoa_don_phi
        WHERE id = OLD.hoa_don_id
        FOR UPDATE;
        IF v_status IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_THANH_TOAN') THEN
            RAISE EXCEPTION 'Hoa don % dang bi khoa (%); khong duoc sua/xoa chi tiet',
                OLD.hoa_don_id, v_status;
        END IF;
    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        SELECT trang_thai INTO v_status
        FROM hoa_don_phi
        WHERE id = NEW.hoa_don_id
        FOR UPDATE;
        IF v_status IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_THANH_TOAN') THEN
            RAISE EXCEPTION 'Hoa don % dang bi khoa (%); khong duoc them/chuyen chi tiet',
                NEW.hoa_don_id, v_status;
        END IF;
    END IF;

    RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_chi_tiet_hoa_don_guard_lock ON chi_tiet_hoa_don;
CREATE TRIGGER trg_chi_tiet_hoa_don_guard_lock
BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_hoa_don
FOR EACH ROW
EXECUTE FUNCTION guard_chi_tiet_hoa_don_lock();

-- 5e. Đảm bảo biên lai khớp đúng hóa đơn, số tiền và chỉ cấp cho giao dịch DA_DUYET
CREATE OR REPLACE FUNCTION verify_bien_lai_payment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_tt thanh_toan%ROWTYPE;
BEGIN
    SELECT * INTO v_tt FROM thanh_toan WHERE id = NEW.thanh_toan_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Giao dich thanh toan khong ton tai (id=%)', NEW.thanh_toan_id;
    END IF;
    IF v_tt.trang_thai <> 'DA_DUYET' THEN
        RAISE EXCEPTION 'Chi phat hanh bien lai cho thanh toan DA_DUYET (id=%, trang_thai=%)',
            NEW.thanh_toan_id, v_tt.trang_thai;
    END IF;
    IF NEW.hoa_don_id <> v_tt.hoa_don_id THEN
        RAISE EXCEPTION 'bien_lai.hoa_don_id (%) khong khop thanh_toan.hoa_don_id (%)',
            NEW.hoa_don_id, v_tt.hoa_don_id;
    END IF;
    IF NEW.so_tien <> v_tt.so_tien THEN
        RAISE EXCEPTION 'bien_lai.so_tien (%) khong khop thanh_toan.so_tien (%)',
            NEW.so_tien, v_tt.so_tien;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_bien_lai_verify_payment ON bien_lai;
CREATE TRIGGER trg_bien_lai_verify_payment
BEFORE INSERT OR UPDATE ON bien_lai
FOR EACH ROW
EXECUTE FUNCTION verify_bien_lai_payment();

-- ============================================================
-- 6. Tự động chuyển QUA_HAN sau 15 ngày từ ngay_phat_hanh
--    + sửa partial index + view thời gian thực
-- ============================================================
DROP INDEX IF EXISTS idx_hoa_don_phi_overdue_scan;
CREATE INDEX idx_hoa_don_phi_overdue_scan
    ON hoa_don_phi (ngay_phat_hanh, id)
    WHERE trang_thai IN ('CHUA_THANH_TOAN', 'QUA_HAN');

-- Mốc quá hạn: ngày Việt Nam > ngay_phat_hanh + 15 (từ ngày thứ 16 trở đi).
-- Nếu muốn tính ngày thứ 15 đã là quá hạn, đổi ">" thành ">=".
CREATE OR REPLACE FUNCTION cap_nhat_hoa_don_qua_han(
    p_as_of DATE DEFAULT (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_updated INT;
BEGIN
    UPDATE hoa_don_phi h
    SET trang_thai = 'QUA_HAN'
    WHERE h.trang_thai = 'CHUA_THANH_TOAN'
      AND p_as_of > h.ngay_phat_hanh + 15
      AND NOT EXISTS (
          SELECT 1
          FROM thanh_toan t
          WHERE t.hoa_don_id = h.id
            AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
      );

    GET DIAGNOSTICS v_updated = ROW_COUNT;
    RETURN v_updated;
END;
$$;

-- Đồng bộ ngay các hóa đơn hiện hữu đã quá 15 ngày từ ngay_phat_hanh
SELECT cap_nhat_hoa_don_qua_han((NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date);

-- View đọc trạng thái thực tế ngay cả khi job hàng ngày chưa kịp chạy
CREATE OR REPLACE VIEW v_hoa_don_phi_thuc_te AS
WITH today AS (
    SELECT (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS as_of
)
SELECT
    h.*,
    (today.as_of - h.ngay_phat_hanh)::int AS so_ngay_tu_phat_hanh,
    GREATEST((today.as_of - (h.ngay_phat_hanh + 15))::int, 0) AS so_ngay_qua_han,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM thanh_toan t
            WHERE t.hoa_don_id = h.id
              AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
        ) THEN COALESCE((
            SELECT CASE WHEN t.trang_thai = 'DA_DUYET' THEN 'DA_THANH_TOAN' ELSE t.trang_thai END
            FROM thanh_toan t
            WHERE t.hoa_don_id = h.id
              AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
            LIMIT 1
        ), h.trang_thai)
        WHEN h.trang_thai = 'DA_THANH_TOAN' THEN h.trang_thai
        WHEN today.as_of > h.ngay_phat_hanh + 15 THEN 'QUA_HAN'
        ELSE h.trang_thai
    END AS trang_thai_hieu_luc,
    (
        EXISTS (
            SELECT 1
            FROM thanh_toan t
            WHERE t.hoa_don_id = h.id
              AND t.trang_thai IN ('CHO_DUYET', 'CHO_XAC_NHAN', 'DA_DUYET')
        )
    ) AS bi_khoa_thanh_toan
FROM hoa_don_phi h
CROSS JOIN today;
