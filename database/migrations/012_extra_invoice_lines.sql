-- Khoản phát sinh quản lý thêm vào hóa đơn của một căn (dịch vụ dùng thêm, gửi xe, ...).
ALTER TABLE chi_tiet_hoa_don
    DROP CONSTRAINT IF EXISTS chi_tiet_hoa_don_loai_dong_check;

ALTER TABLE chi_tiet_hoa_don
    ADD CONSTRAINT chi_tiet_hoa_don_loai_dong_check
        CHECK (loai_dong IN ('KHOAN_PHI', 'TIEN_THUE', 'PHU_THU_QUA_HAN', 'PHI_PHAT_SINH'));
