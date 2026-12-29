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
