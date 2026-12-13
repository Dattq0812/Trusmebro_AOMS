CREATE TABLE IF NOT EXISTS tien_ich (
    id SERIAL PRIMARY KEY,
    toa_nha_id INT NOT NULL REFERENCES toa_nha(id) ON DELETE CASCADE,
    ten VARCHAR(100) NOT NULL,
    mo_ta TEXT,
    suc_chua INT NOT NULL CHECK (suc_chua > 0),
    dang_hoat_dong BOOLEAN NOT NULL DEFAULT TRUE,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS khung_gio_tien_ich (
    id SERIAL PRIMARY KEY,
    tien_ich_id INT NOT NULL REFERENCES tien_ich(id) ON DELETE CASCADE,
    bat_dau TIMESTAMPTZ NOT NULL,
    ket_thuc TIMESTAMPTZ NOT NULL,
    suc_chua INT NOT NULL CHECK (suc_chua > 0),
    CHECK (ket_thuc > bat_dau),
    UNIQUE (tien_ich_id, bat_dau, ket_thuc)
);

CREATE TABLE IF NOT EXISTS dat_tien_ich (
    id SERIAL PRIMARY KEY,
    khung_gio_id INT NOT NULL REFERENCES khung_gio_tien_ich(id) ON DELETE RESTRICT,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    so_luong INT NOT NULL DEFAULT 1 CHECK (so_luong > 0),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'DA_DAT'
        CHECK (trang_thai IN ('DA_DAT', 'DA_HUY')),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    huy_luc TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_tien_ich_toa_nha
    ON tien_ich (toa_nha_id, dang_hoat_dong);

CREATE INDEX IF NOT EXISTS idx_khung_gio_tien_ich_time
    ON khung_gio_tien_ich (tien_ich_id, bat_dau, ket_thuc);

CREATE INDEX IF NOT EXISTS idx_dat_tien_ich_slot_status
    ON dat_tien_ich (khung_gio_id, trang_thai);

CREATE INDEX IF NOT EXISTS idx_dat_tien_ich_user
    ON dat_tien_ich (nguoi_dung_id, tao_luc DESC);

CREATE TABLE IF NOT EXISTS dang_ky_thang_may (
    id SERIAL PRIMARY KEY,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    ngay_chuyen DATE NOT NULL,
    gio_bat_dau TIME NOT NULL,
    gio_ket_thuc TIME NOT NULL,
    ghi_chu VARCHAR(1000),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_DUYET'
        CHECK (trang_thai IN ('CHO_DUYET', 'DA_DUYET', 'TU_CHOI')),
    duyet_boi INT REFERENCES nguoi_dung(id) ON DELETE SET NULL,
    duyet_luc TIMESTAMPTZ,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (gio_ket_thuc > gio_bat_dau)
);

CREATE INDEX IF NOT EXISTS idx_dang_ky_thang_may_user
    ON dang_ky_thang_may (nguoi_dung_id, ngay_chuyen DESC);

CREATE INDEX IF NOT EXISTS idx_dang_ky_thang_may_status
    ON dang_ky_thang_may (trang_thai, ngay_chuyen);

CREATE TABLE IF NOT EXISTS khach_tham (
    id SERIAL PRIMARY KEY,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    ten_khach VARCHAR(100) NOT NULL,
    giay_to VARCHAR(50),
    bat_dau TIMESTAMPTZ NOT NULL,
    ket_thuc TIMESTAMPTZ NOT NULL,
    ghi_chu VARCHAR(500),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ket_thuc > bat_dau)
);

CREATE INDEX IF NOT EXISTS idx_khach_tham_can_ho_time
    ON khach_tham (can_ho_id, bat_dau, ket_thuc);

CREATE INDEX IF NOT EXISTS idx_khach_tham_user_time
    ON khach_tham (nguoi_dung_id, bat_dau DESC);

CREATE TABLE IF NOT EXISTS dang_ky_dich_vu (
    id SERIAL PRIMARY KEY,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    ten_dich_vu VARCHAR(100) NOT NULL,
    mo_ta TEXT,
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_DUYET'
        CHECK (trang_thai IN ('CHO_DUYET', 'DA_DUYET', 'TU_CHOI')),
    duyet_boi INT REFERENCES nguoi_dung(id) ON DELETE SET NULL,
    duyet_luc TIMESTAMPTZ,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dang_ky_dich_vu_status
    ON dang_ky_dich_vu (trang_thai, tao_luc DESC);

CREATE INDEX IF NOT EXISTS idx_dang_ky_dich_vu_user
    ON dang_ky_dich_vu (nguoi_dung_id, tao_luc DESC);
