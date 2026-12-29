ALTER TABLE thanh_toan
    ADD COLUMN IF NOT EXISTS thanh_toan_gia_lap BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE thanh_toan
    ADD CONSTRAINT chk_thanh_toan_gia_lap_chuyen_khoan
    CHECK (NOT thanh_toan_gia_lap OR phuong_thuc = 'CHUYEN_KHOAN');

CREATE OR REPLACE FUNCTION guard_thanh_toan_gia_lap()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.thanh_toan_gia_lap IS DISTINCT FROM OLD.thanh_toan_gia_lap THEN
        RAISE EXCEPTION 'Khong duoc thay doi loai giao dich gia lap';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_thanh_toan_gia_lap_guard
BEFORE UPDATE OF thanh_toan_gia_lap ON thanh_toan
FOR EACH ROW EXECUTE FUNCTION guard_thanh_toan_gia_lap();
