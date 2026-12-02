ALTER TABLE nguoi_dung
    DROP CONSTRAINT IF EXISTS nguoi_dung_vai_tro_check,
    DROP CONSTRAINT IF EXISTS chk_nguoi_dung_vai_tro;

ALTER TABLE nguoi_dung
    ADD CONSTRAINT chk_nguoi_dung_vai_tro
    CHECK (vai_tro IN ('QUAN_LY', 'CU_DAN', 'KY_THUAT'));

CREATE TABLE IF NOT EXISTS su_co (
    id SERIAL PRIMARY KEY,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    tieu_de VARCHAR(150) NOT NULL,
    mo_ta TEXT NOT NULL,
    danh_muc VARCHAR(50),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'MOI'
        CHECK (trang_thai IN ('MOI', 'DA_TIEP_NHAN', 'DANG_XU_LY', 'DA_HOAN_TAT', 'DA_DONG')),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    cap_nhat_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    hoan_tat_luc TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS phan_cong_su_co (
    id SERIAL PRIMARY KEY,
    su_co_id INT NOT NULL REFERENCES su_co(id) ON DELETE CASCADE,
    nhan_vien_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    phan_cong_boi INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    phan_cong_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ket_thuc_luc TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_phan_cong_su_co_dang_hieu_luc
    ON phan_cong_su_co (su_co_id)
    WHERE ket_thuc_luc IS NULL;

CREATE INDEX IF NOT EXISTS idx_phan_cong_nhan_vien_dang_hieu_luc
    ON phan_cong_su_co (nhan_vien_id, su_co_id)
    WHERE ket_thuc_luc IS NULL;

CREATE TABLE IF NOT EXISTS lich_su_su_co (
    id SERIAL PRIMARY KEY,
    su_co_id INT NOT NULL REFERENCES su_co(id) ON DELETE CASCADE,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    hanh_dong VARCHAR(30) NOT NULL
        CHECK (hanh_dong IN ('TAO_MOI', 'TIEP_NHAN', 'PHAN_CONG', 'CAP_NHAT_TRANG_THAI', 'DANH_GIA')),
    trang_thai_cu VARCHAR(20),
    trang_thai_moi VARCHAR(20) NOT NULL,
    ghi_chu TEXT,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_lich_su_su_co
    ON lich_su_su_co (su_co_id, tao_luc, id);

CREATE TABLE IF NOT EXISTS danh_gia_su_co (
    id SERIAL PRIMARY KEY,
    su_co_id INT NOT NULL UNIQUE REFERENCES su_co(id) ON DELETE CASCADE,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    diem SMALLINT NOT NULL CHECK (diem BETWEEN 1 AND 5),
    nhan_xet VARCHAR(1000),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_su_co_nguoi_dung_trang_thai
    ON su_co (nguoi_dung_id, trang_thai, tao_luc DESC);

CREATE INDEX IF NOT EXISTS idx_su_co_can_ho_trang_thai
    ON su_co (can_ho_id, trang_thai, tao_luc DESC);
