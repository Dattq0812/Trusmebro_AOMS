-- Vị trí và ảnh sự cố, ảnh biên lai chuyển khoản. Ảnh nằm trên Supabase Storage, ở đây chỉ lưu đường dẫn.
ALTER TABLE su_co
    ADD COLUMN vi_tri VARCHAR(20) NOT NULL DEFAULT 'CAN_HO'
        CHECK (vi_tri IN ('CAN_HO', 'HANH_LANG', 'HAM_XE', 'KHAC')),
    ADD COLUMN anh_url TEXT;

ALTER TABLE thanh_toan
    ADD COLUMN anh_bien_lai TEXT;
