-- Toàn bộ cấu trúc database AOMS. Chạy một lần trên database trống, sau đó chạy seed.sql.
-- Tệp này do `npm run schema:build` ghép từ database/migrations, không sửa tay.
BEGIN;

DO $$
BEGIN
    IF to_regclass('public.nguoi_dung') IS NOT NULL THEN
        RAISE EXCEPTION 'Database đã có bảng AOMS. schema.sql chỉ dành cho database trống; hãy dùng npm run migrate.';
    END IF;
END $$;

-- ===== 001_initial_schema.sql =====
CREATE TABLE IF NOT EXISTS nguoi_dung (
    id SERIAL PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    mat_khau_hash VARCHAR(255) NOT NULL,
    ho_ten VARCHAR(100) NOT NULL,
    sdt VARCHAR(20),
    vai_tro VARCHAR(20) NOT NULL CHECK (vai_tro IN ('QUAN_LY', 'CU_DAN'))
);

CREATE TABLE IF NOT EXISTS toa_nha (
    id SERIAL PRIMARY KEY,
    ten VARCHAR(100) NOT NULL,
    dia_chi TEXT
);

CREATE TABLE IF NOT EXISTS can_ho (
    id SERIAL PRIMARY KEY,
    toa_nha_id INT NOT NULL REFERENCES toa_nha(id) ON DELETE CASCADE,
    ma_can_ho VARCHAR(20) NOT NULL,
    dien_tich NUMERIC(10, 2) NOT NULL CHECK (dien_tich > 0),
    UNIQUE(toa_nha_id, ma_can_ho)
);

CREATE TABLE IF NOT EXISTS cu_dan (
    id SERIAL PRIMARY KEY,
    nguoi_dung_id INT REFERENCES nguoi_dung(id) ON DELETE CASCADE,
    can_ho_id INT REFERENCES can_ho(id) ON DELETE CASCADE,
    vai_tro_cu_dan VARCHAR(50) NOT NULL CHECK (vai_tro_cu_dan IN ('CHU_SO_HUU', 'NGUOI_THUE')),
    bat_dau DATE NOT NULL,
    ket_thuc DATE,
    CHECK (ket_thuc IS NULL OR ket_thuc >= bat_dau)
);

CREATE TABLE IF NOT EXISTS khoan_phi (
    id SERIAL PRIMARY KEY,
    toa_nha_id INT REFERENCES toa_nha(id) ON DELETE CASCADE,
    ten VARCHAR(100) NOT NULL,
    cach_tinh VARCHAR(50) NOT NULL,
    don_gia NUMERIC(15, 2) NOT NULL
);

CREATE TABLE IF NOT EXISTS hoa_don_phi (
    id SERIAL PRIMARY KEY,
    can_ho_id INT REFERENCES can_ho(id) ON DELETE CASCADE,
    thang VARCHAR(7) NOT NULL,
    tong_tien NUMERIC(15, 2) DEFAULT 0,
    han_nop DATE NOT NULL,
    trang_thai VARCHAR(50) DEFAULT 'CHUA_THANH_TOAN'
);

CREATE TABLE IF NOT EXISTS chi_tiet_hoa_don (
    id SERIAL PRIMARY KEY,
    hoa_don_id INT REFERENCES hoa_don_phi(id) ON DELETE CASCADE,
    khoan_phi_id INT REFERENCES khoan_phi(id) ON DELETE CASCADE,
    ten_khoan VARCHAR(100) NOT NULL,
    so_luong NUMERIC(10, 2) NOT NULL,
    don_gia NUMERIC(15, 2) NOT NULL,
    thanh_tien NUMERIC(15, 2) NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_cu_dan_quan_he_dang_hieu_luc
    ON cu_dan (nguoi_dung_id, can_ho_id)
    WHERE ket_thuc IS NULL;

CREATE INDEX IF NOT EXISTS idx_cu_dan_nguoi_dung_hieu_luc
    ON cu_dan (nguoi_dung_id, can_ho_id, bat_dau, ket_thuc);

-- ===== 002_phase2_auth_apartment.sql =====
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_nguoi_dung_vai_tro'
    ) THEN
        ALTER TABLE nguoi_dung
            ADD CONSTRAINT chk_nguoi_dung_vai_tro
            CHECK (vai_tro IN ('QUAN_LY', 'CU_DAN'));
    END IF;
END $$;

ALTER TABLE can_ho
    ALTER COLUMN toa_nha_id SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_can_ho_dien_tich'
    ) THEN
        ALTER TABLE can_ho
            ADD CONSTRAINT chk_can_ho_dien_tich CHECK (dien_tich > 0);
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_cu_dan_vai_tro'
    ) THEN
        ALTER TABLE cu_dan
            ADD CONSTRAINT chk_cu_dan_vai_tro
            CHECK (vai_tro_cu_dan IN ('CHU_SO_HUU', 'NGUOI_THUE'));
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_cu_dan_ngay'
    ) THEN
        ALTER TABLE cu_dan
            ADD CONSTRAINT chk_cu_dan_ngay
            CHECK (ket_thuc IS NULL OR ket_thuc >= bat_dau);
    END IF;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS uq_cu_dan_quan_he_dang_hieu_luc
    ON cu_dan (nguoi_dung_id, can_ho_id)
    WHERE ket_thuc IS NULL;

CREATE INDEX IF NOT EXISTS idx_cu_dan_nguoi_dung_hieu_luc
    ON cu_dan (nguoi_dung_id, can_ho_id, bat_dau, ket_thuc);

-- ===== 003_phase3_billing.sql =====
ALTER TABLE hoa_don_phi
    ADD CONSTRAINT uq_hoa_don_phi_can_ho_thang UNIQUE (can_ho_id, thang);

ALTER TABLE hoa_don_phi
    ALTER COLUMN can_ho_id SET NOT NULL,
    ALTER COLUMN tong_tien SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_hoa_don_phi_trang_thai'
    ) THEN
        ALTER TABLE hoa_don_phi
            ADD CONSTRAINT chk_hoa_don_phi_trang_thai
            CHECK (trang_thai IN ('CHUA_THANH_TOAN', 'CHO_DUYET', 'DA_THANH_TOAN', 'QUA_HAN'));
    END IF;
END $$;

CREATE TABLE IF NOT EXISTS thanh_toan (
    id SERIAL PRIMARY KEY,
    hoa_don_id INT NOT NULL REFERENCES hoa_don_phi(id) ON DELETE CASCADE,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    ma_giao_dich VARCHAR(100) NOT NULL UNIQUE,
    so_tien NUMERIC(15, 2) NOT NULL CHECK (so_tien > 0),
    phuong_thuc VARCHAR(50) NOT NULL,
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_DUYET'
        CHECK (trang_thai IN ('CHO_DUYET', 'DA_DUYET', 'TU_CHOI', 'THAT_BAI')),
    ghi_chu TEXT,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    cap_nhat_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    duyet_boi INT REFERENCES nguoi_dung(id) ON DELETE SET NULL,
    duyet_luc TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS bien_lai (
    id SERIAL PRIMARY KEY,
    thanh_toan_id INT NOT NULL UNIQUE REFERENCES thanh_toan(id) ON DELETE RESTRICT,
    hoa_don_id INT NOT NULL REFERENCES hoa_don_phi(id) ON DELETE RESTRICT,
    so_bien_lai VARCHAR(100) NOT NULL UNIQUE,
    so_tien NUMERIC(15, 2) NOT NULL CHECK (so_tien > 0),
    phat_hanh_luc TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_hoa_don_phi_can_ho_thang
    ON hoa_don_phi (can_ho_id, thang);

CREATE INDEX IF NOT EXISTS idx_thanh_toan_trang_thai
    ON thanh_toan (trang_thai, tao_luc);

CREATE INDEX IF NOT EXISTS idx_thanh_toan_hoa_don
    ON thanh_toan (hoa_don_id, trang_thai);

CREATE INDEX IF NOT EXISTS idx_bien_lai_hoa_don
    ON bien_lai (hoa_don_id);

-- ===== 004_phase4_incidents.sql =====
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

-- ===== 005_phase5_services.sql =====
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

-- ===== 006_phase6_notifications.sql =====
CREATE TABLE IF NOT EXISTS thong_bao (
    id SERIAL PRIMARY KEY,
    nguoi_dung_tao INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE RESTRICT,
    tieu_de VARCHAR(150) NOT NULL,
    noi_dung TEXT NOT NULL,
    pham_vi VARCHAR(20) NOT NULL CHECK (pham_vi IN ('TOAN_KHU', 'TOA_NHA', 'CAN_HO')),
    toa_nha_id INT REFERENCES toa_nha(id) ON DELETE CASCADE,
    can_ho_id INT REFERENCES can_ho(id) ON DELETE CASCADE,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (
        (pham_vi = 'TOAN_KHU' AND toa_nha_id IS NULL AND can_ho_id IS NULL)
        OR (pham_vi = 'TOA_NHA' AND toa_nha_id IS NOT NULL AND can_ho_id IS NULL)
        OR (pham_vi = 'CAN_HO' AND can_ho_id IS NOT NULL)
    )
);

CREATE TABLE IF NOT EXISTS thong_bao_nguoi_nhan (
    id SERIAL PRIMARY KEY,
    thong_bao_id INT NOT NULL REFERENCES thong_bao(id) ON DELETE CASCADE,
    nguoi_dung_id INT NOT NULL REFERENCES nguoi_dung(id) ON DELETE CASCADE,
    da_doc_luc TIMESTAMPTZ,
    UNIQUE (thong_bao_id, nguoi_dung_id)
);

CREATE INDEX IF NOT EXISTS idx_thong_bao_tao_luc
    ON thong_bao (tao_luc DESC);

CREATE INDEX IF NOT EXISTS idx_thong_bao_nguoi_nhan_user
    ON thong_bao_nguoi_nhan (nguoi_dung_id, da_doc_luc, thong_bao_id);

-- ===== 007_phase7_contracts_bookings.sql =====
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

-- ===== 008_overdue_penalties.sql =====
ALTER TABLE chi_tiet_hoa_don
    ALTER COLUMN khoan_phi_id DROP NOT NULL,
    ADD COLUMN loai_dong VARCHAR(30) NOT NULL DEFAULT 'KHOAN_PHI'
        CHECK (loai_dong IN ('KHOAN_PHI', 'TIEN_THUE', 'PHU_THU_QUA_HAN'));

UPDATE chi_tiet_hoa_don
SET loai_dong = 'PHU_THU_QUA_HAN'
WHERE ten_khoan LIKE 'Phí phụ thu chậm thanh toán%';

UPDATE chi_tiet_hoa_don
SET loai_dong = 'TIEN_THUE'
WHERE ten_khoan LIKE 'Tiền thuê căn hộ%';

CREATE UNIQUE INDEX IF NOT EXISTS uq_chi_tiet_hoa_don_overdue_penalty
    ON chi_tiet_hoa_don (hoa_don_id)
    WHERE loai_dong = 'PHU_THU_QUA_HAN';

ALTER TABLE hoa_don_phi
    ADD COLUMN cap_canh_bao SMALLINT NOT NULL DEFAULT 0
        CHECK (cap_canh_bao BETWEEN 0 AND 3),
    ADD COLUMN so_tien_phat NUMERIC(15, 2) NOT NULL DEFAULT 0
        CHECK (so_tien_phat >= 0),
    ADD COLUMN ma_canh_bao VARCHAR(30)
        CHECK (ma_canh_bao IS NULL OR ma_canh_bao IN (
            'NHAC_QUA_HAN',
            'CANH_BAO_1',
            'CANH_BAO_2',
            'CANH_BAO_CUOI'
        ));

CREATE TABLE hoa_don_canh_bao_qua_han (
    id SERIAL PRIMARY KEY,
    hoa_don_id INT NOT NULL REFERENCES hoa_don_phi(id) ON DELETE CASCADE,
    ma_canh_bao VARCHAR(30) NOT NULL
        CHECK (ma_canh_bao IN (
            'NHAC_QUA_HAN',
            'CANH_BAO_1',
            'CANH_BAO_2',
            'CANH_BAO_CUOI'
        )),
    cap_canh_bao SMALLINT NOT NULL CHECK (cap_canh_bao BETWEEN 0 AND 3),
    so_ngay_qua_han INT NOT NULL CHECK (so_ngay_qua_han > 0),
    tien_goc NUMERIC(15, 2) NOT NULL CHECK (tien_goc >= 0),
    tien_phat NUMERIC(15, 2) NOT NULL CHECK (tien_phat >= 0),
    thong_bao_id INT REFERENCES thong_bao(id) ON DELETE SET NULL,
    tao_luc TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (hoa_don_id, ma_canh_bao),
    CHECK (
        (ma_canh_bao = 'NHAC_QUA_HAN' AND cap_canh_bao = 0)
        OR (ma_canh_bao = 'CANH_BAO_1' AND cap_canh_bao = 1)
        OR (ma_canh_bao = 'CANH_BAO_2' AND cap_canh_bao = 2)
        OR (ma_canh_bao = 'CANH_BAO_CUOI' AND cap_canh_bao = 3)
    )
);

INSERT INTO hoa_don_canh_bao_qua_han
    (hoa_don_id, ma_canh_bao, cap_canh_bao, so_ngay_qua_han,
     tien_goc, tien_phat, thong_bao_id)
SELECT hd.id, 'NHAC_QUA_HAN', 0,
       GREATEST(CURRENT_DATE - hd.han_nop, 1),
       COALESCE((
           SELECT SUM(ct.thanh_tien)
           FROM chi_tiet_hoa_don ct
           WHERE ct.hoa_don_id = hd.id AND ct.loai_dong <> 'PHU_THU_QUA_HAN'
       ), 0),
       0,
       nn.thong_bao_id
FROM hoa_don_nhac_nho nn
JOIN hoa_don_phi hd ON hd.id = nn.hoa_don_id
WHERE nn.loai = 'QUA_HAN'
  AND hd.trang_thai = 'CHUA_THANH_TOAN'
  AND hd.han_nop < CURRENT_DATE
ON CONFLICT (hoa_don_id, ma_canh_bao) DO NOTHING;

CREATE INDEX idx_hoa_don_phi_overdue_scan
    ON hoa_don_phi (han_nop, id)
    WHERE trang_thai = 'CHUA_THANH_TOAN';

CREATE INDEX idx_cu_dan_active_by_can_ho
    ON cu_dan (can_ho_id, nguoi_dung_id, bat_dau, ket_thuc);

CREATE INDEX idx_hoa_don_canh_bao_invoice_time
    ON hoa_don_canh_bao_qua_han (hoa_don_id, tao_luc DESC);

-- ===== 009_contract_details.sql =====
ALTER TABLE hop_dong_thue
    ADD COLUMN ma_hop_dong VARCHAR(16)
        GENERATED ALWAYS AS ('HD-' || LPAD(id::text, 10, '0')) STORED UNIQUE,
    ADD COLUMN tien_dat_coc NUMERIC(15, 2) NOT NULL DEFAULT 0
        CHECK (tien_dat_coc >= 0),
    ADD COLUMN dieu_khoan TEXT,
    ADD COLUMN ten_ben_cho_thue VARCHAR(150),
    ADD COLUMN sdt_ben_cho_thue VARCHAR(20),
    ADD COLUMN email_ben_cho_thue VARCHAR(254),
    ADD COLUMN dia_chi_ben_cho_thue VARCHAR(500),
    ADD COLUMN ky_boi INT REFERENCES nguoi_dung(id) ON DELETE SET NULL,
    ADD COLUMN cham_dut_boi INT REFERENCES nguoi_dung(id) ON DELETE SET NULL;

-- ===== 010_contract_pdf_confirmations.sql =====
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

-- ===== 011_fix_billing_rules_and_schema_fixes.sql =====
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

-- ===== 012_extra_invoice_lines.sql =====
-- Khoản phát sinh quản lý thêm vào hóa đơn của một căn (dịch vụ dùng thêm, gửi xe, ...).
ALTER TABLE chi_tiet_hoa_don
    DROP CONSTRAINT IF EXISTS chi_tiet_hoa_don_loai_dong_check;

ALTER TABLE chi_tiet_hoa_don
    ADD CONSTRAINT chi_tiet_hoa_don_loai_dong_check
        CHECK (loai_dong IN ('KHOAN_PHI', 'TIEN_THUE', 'PHU_THU_QUA_HAN', 'PHI_PHAT_SINH'));

-- ===== 013_fee_cycle.sql =====
-- Kỳ thu của khoản phí: mỗi tháng một lần hoặc mỗi tuần một lần (vẫn gộp vào hóa đơn tháng).
ALTER TABLE khoan_phi
    ADD COLUMN chu_ky VARCHAR(10) NOT NULL DEFAULT 'THANG'
        CHECK (chu_ky IN ('THANG', 'TUAN'));

-- ===== 014_fee_quantities.sql =====
-- Số lượng thật của khoản phí THEO_SO_LUONG (m³ nước, số xe) theo từng căn hộ và tháng.
-- Tháng chưa nhập thì dùng số của tháng gần nhất trước đó.
CREATE TABLE so_luong_phi (
    khoan_phi_id INT NOT NULL REFERENCES khoan_phi(id) ON DELETE CASCADE,
    can_ho_id INT NOT NULL REFERENCES can_ho(id) ON DELETE CASCADE,
    thang VARCHAR(7) NOT NULL CHECK (thang ~ '^\d{4}-(0[1-9]|1[0-2])$'),
    so_luong NUMERIC(10, 2) NOT NULL CHECK (so_luong >= 0),
    PRIMARY KEY (khoan_phi_id, can_ho_id, thang)
);

-- Trước migration này mọi căn đều bị tính số lượng 1; giữ nguyên cho đến khi quản lý nhập số thật.
INSERT INTO so_luong_phi (khoan_phi_id, can_ho_id, thang, so_luong)
SELECT kp.id, c.id, '2000-01', 1
FROM khoan_phi kp
JOIN can_ho c ON c.toa_nha_id = kp.toa_nha_id
WHERE kp.cach_tinh = 'THEO_SO_LUONG';

-- ===== 015_photos_incident_location.sql =====
-- Vị trí và ảnh sự cố, ảnh biên lai chuyển khoản. Ảnh nằm trên Supabase Storage, ở đây chỉ lưu đường dẫn.
ALTER TABLE su_co
    ADD COLUMN vi_tri VARCHAR(20) NOT NULL DEFAULT 'CAN_HO'
        CHECK (vi_tri IN ('CAN_HO', 'HANH_LANG', 'HAM_XE', 'KHAC')),
    ADD COLUMN anh_url TEXT;

ALTER TABLE thanh_toan
    ADD COLUMN anh_bien_lai TEXT;

-- ===== 016_visitor_status.sql =====
-- Khách đăng ký -> đã vào -> đã ra, do ban quản lý ghi nhận.
ALTER TABLE khach_tham
    ADD COLUMN trang_thai VARCHAR(20) NOT NULL DEFAULT 'DA_DANG_KY'
        CHECK (trang_thai IN ('DA_DANG_KY', 'DA_VAO', 'DA_RA'));

-- ===== 017_simulated_payments.sql =====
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

-- Đánh dấu đã chạy để npm run migrate chỉ chạy các migration thêm sau này.
CREATE TABLE schema_migrations (
    version VARCHAR(255) PRIMARY KEY,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO schema_migrations (version) VALUES
    ('001_initial_schema.sql'),
    ('002_phase2_auth_apartment.sql'),
    ('003_phase3_billing.sql'),
    ('004_phase4_incidents.sql'),
    ('005_phase5_services.sql'),
    ('006_phase6_notifications.sql'),
    ('007_phase7_contracts_bookings.sql'),
    ('008_overdue_penalties.sql'),
    ('009_contract_details.sql'),
    ('010_contract_pdf_confirmations.sql'),
    ('011_fix_billing_rules_and_schema_fixes.sql'),
    ('012_extra_invoice_lines.sql'),
    ('013_fee_cycle.sql'),
    ('014_fee_quantities.sql'),
    ('015_photos_incident_location.sql'),
    ('016_visitor_status.sql'),
    ('017_simulated_payments.sql');

COMMIT;
