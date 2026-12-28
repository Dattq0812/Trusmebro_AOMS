ALTER TABLE hop_dong_thue
    ADD COLUMN nguoi_cho_thue_id INT REFERENCES nguoi_dung(id) ON DELETE RESTRICT;

CREATE TABLE hop_don_tai_lieu (
    id SERIAL PRIMARY KEY,
    hop_dong_id INT NOT NULL UNIQUE
        REFERENCES hop_dong_thue(id) ON DELETE CASCADE,
    pdf_data BYTEA NOT NULL,
    sha256 CHAR(64) NOT NULL,
    file_size INT NOT NULL CHECK (file_size BETWEEN 1 AND 10485760),
    tai_len_boi INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    tai_len_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    chu_so_huu_xac_nhan_boi INT REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    chu_so_huu_xac_nhan_luc TIMESTAMPTZ,
    nguoi_thue_xac_nhan_boi INT REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    nguoi_thue_xac_nhan_luc TIMESTAMPTZ,
    CHECK ((chu_so_huu_xac_nhan_boi IS NULL) = (chu_so_huu_xac_nhan_luc IS NULL)),
    CHECK ((nguoi_thue_xac_nhan_boi IS NULL) = (nguoi_thue_xac_nhan_luc IS NULL))
);

CREATE FUNCTION prevent_confirmed_contract_pdf_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.chu_so_huu_xac_nhan_luc IS NOT NULL
           OR OLD.nguoi_thue_xac_nhan_luc IS NOT NULL THEN
            RAISE EXCEPTION 'Confirmed contract PDF content is immutable';
        END IF;
        RETURN OLD;
    END IF;

    IF OLD.chu_so_huu_xac_nhan_luc IS NOT NULL
       OR OLD.nguoi_thue_xac_nhan_luc IS NOT NULL THEN
        IF NEW.pdf_data IS DISTINCT FROM OLD.pdf_data
           OR NEW.sha256 IS DISTINCT FROM OLD.sha256
           OR NEW.file_size IS DISTINCT FROM OLD.file_size THEN
            RAISE EXCEPTION 'Confirmed contract PDF content is immutable';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_immutable_confirmed_contract_pdf
BEFORE UPDATE OR DELETE ON hop_don_tai_lieu
FOR EACH ROW
EXECUTE FUNCTION prevent_confirmed_contract_pdf_changes();
