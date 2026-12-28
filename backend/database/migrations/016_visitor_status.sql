-- Khách đăng ký -> đã vào -> đã ra, do ban quản lý ghi nhận.
ALTER TABLE khach_tham
    ADD COLUMN trang_thai VARCHAR(20) NOT NULL DEFAULT 'DA_DANG_KY'
        CHECK (trang_thai IN ('DA_DANG_KY', 'DA_VAO', 'DA_RA'));
