ALTER TABLE can_ho
    ADD COLUMN IF NOT EXISTS tang SMALLINT CHECK (tang IS NULL OR tang >= 0),
    ADD COLUMN IF NOT EXISTS so_phong_ngu SMALLINT CHECK (so_phong_ngu IS NULL OR so_phong_ngu >= 0),
    ADD COLUMN IF NOT EXISTS so_phong_tam SMALLINT CHECK (so_phong_tam IS NULL OR so_phong_tam >= 0),
    ADD COLUMN IF NOT EXISTS huong VARCHAR(50),
    ADD COLUMN IF NOT EXISTS trang_thai_can_ho VARCHAR(30) NOT NULL DEFAULT 'DANG_SU_DUNG'
        CHECK (trang_thai_can_ho IN ('DANG_SU_DUNG', 'TRONG', 'BAO_TRI')),
    ADD COLUMN IF NOT EXISTS ghi_chu_ban_giao TEXT,
    ADD COLUMN IF NOT EXISTS ma_dong_ho_dien VARCHAR(50),
    ADD COLUMN IF NOT EXISTS ma_dong_ho_nuoc VARCHAR(50);

CREATE TABLE IF NOT EXISTS hop_dong_thue (
    id SERIAL PRIMARY KEY,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    nguoi_thue_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    ngay_bat_dau DATE NOT NULL,
    ngay_ket_thuc DATE,
    tien_thue NUMERIC(15, 2) NOT NULL CHECK (tien_thue > 0),
    ngay_phat_hanh SMALLINT NOT NULL DEFAULT 1 CHECK (ngay_phat_hanh BETWEEN 1 AND 28),
    ngay_den_han SMALLINT NOT NULL DEFAULT 10 CHECK (ngay_den_han BETWEEN 1 AND 28),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'NHAP'
        CHECK (trang_thai IN ('NHAP', 'DA_KY', 'DA_CHAM_DUT')),
    ky_luc TIMESTAMPTZ,
    cham_dut_luc TIMESTAMPTZ,
    ly_do_cham_dut VARCHAR(1000),
    tao_boi INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ngay_ket_thuc IS NULL OR ngay_ket_thuc >= ngay_bat_dau),
    CHECK (
        (trang_thai = 'NHAP' AND ky_luc IS NULL AND cham_dut_luc IS NULL)
        OR (trang_thai = 'DA_KY' AND ky_luc IS NOT NULL AND cham_dut_luc IS NULL)
        OR (trang_thai = 'DA_CHAM_DUT' AND ky_luc IS NOT NULL AND cham_dut_luc IS NOT NULL)
    )
);

CREATE INDEX IF NOT EXISTS idx_hop_dong_thue_can_ho_status
    ON hop_dong_thue (can_ho_id, trang_thai, ngay_bat_dau, ngay_ket_thuc);
CREATE INDEX IF NOT EXISTS idx_hop_dong_thue_nguoi_thue
    ON hop_dong_thue (nguoi_thue_id, tao_luc DESC);

ALTER TABLE hoa_don_phi
    ADD COLUMN IF NOT EXISTS hop_dong_id INT REFERENCES hop_dong_thue(id) ON DELETE RESTRICT,
    ADD COLUMN IF NOT EXISTS nguon_phat_hanh VARCHAR(20) NOT NULL DEFAULT 'THU_CONG'
        CHECK (nguon_phat_hanh IN ('THU_CONG', 'TU_DONG'));

CREATE INDEX IF NOT EXISTS idx_hoa_don_phi_hop_dong
    ON hoa_don_phi (hop_dong_id, thang);

ALTER TABLE khung_gio_tien_ich
    ADD COLUMN IF NOT EXISTS gioi_han_moi_nguoi INT
        CHECK (gioi_han_moi_nguoi IS NULL OR gioi_han_moi_nguoi > 0);

ALTER TABLE dat_tien_ich
    ADD COLUMN IF NOT EXISTS can_ho_id INT REFERENCES can_ho(id) ON DELETE SET NULL;

CREATE TABLE IF NOT EXISTS dich_vu (
    id SERIAL PRIMARY KEY,
    toa_nha_id INT NOT NULL REFERENCES toa_nha(id) ON DELETE CASCADE,
    ma_dich_vu VARCHAR(40) NOT NULL,
    ten VARCHAR(100) NOT NULL,
    nhom VARCHAR(60),
    mo_ta TEXT,
    don_gia NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (don_gia >= 0),
    thoi_luong_phut INT NOT NULL DEFAULT 60 CHECK (thoi_luong_phut > 0),
    dang_hoat_dong BOOLEAN NOT NULL DEFAULT TRUE,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (toa_nha_id, ma_dich_vu)
);

CREATE TABLE IF NOT EXISTS khung_gio_dich_vu (
    id SERIAL PRIMARY KEY,
    dich_vu_id INT NOT NULL REFERENCES dich_vu(id) ON DELETE CASCADE,
    bat_dau TIMESTAMPTZ NOT NULL,
    ket_thuc TIMESTAMPTZ NOT NULL,
    suc_chua INT NOT NULL CHECK (suc_chua > 0),
    gioi_han_moi_nguoi INT CHECK (gioi_han_moi_nguoi IS NULL OR gioi_han_moi_nguoi > 0),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (ket_thuc > bat_dau),
    UNIQUE (dich_vu_id, bat_dau, ket_thuc)
);

CREATE TABLE IF NOT EXISTS dat_dich_vu (
    id SERIAL PRIMARY KEY,
    khung_gio_id INT NOT NULL REFERENCES khung_gio_dich_vu(id) ON DELETE RESTRICT,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE RESTRICT,
    so_luong INT NOT NULL DEFAULT 1 CHECK (so_luong > 0),
    don_gia NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (don_gia >= 0),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'DA_DAT'
        CHECK (trang_thai IN ('DA_DAT', 'DA_HUY')),
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    huy_luc TIMESTAMPTZ
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_dat_dich_vu_active_user_slot
    ON dat_dich_vu (khung_gio_id, nguoi_dung_id)
    WHERE trang_thai = 'DA_DAT';
CREATE INDEX IF NOT EXISTS idx_khung_gio_dich_vu_time
    ON khung_gio_dich_vu (dich_vu_id, bat_dau, ket_thuc);
CREATE INDEX IF NOT EXISTS idx_dat_dich_vu_slot_status
    ON dat_dich_vu (khung_gio_id, trang_thai);
CREATE INDEX IF NOT EXISTS idx_dat_dich_vu_user_time
    ON dat_dich_vu (nguoi_dung_id, tao_luc DESC);

CREATE TABLE IF NOT EXISTS hoa_don_nhac_nho (
    id SERIAL PRIMARY KEY,
    hoa_don_id INT NOT NULL REFERENCES hoa_don_phi(id) ON DELETE CASCADE,
    loai VARCHAR(20) NOT NULL CHECK (loai IN ('SAP_DEN_HAN', 'QUA_HAN')),
    thong_bao_id INT REFERENCES thong_bao(id) ON DELETE SET NULL,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (hoa_don_id, loai)
);
