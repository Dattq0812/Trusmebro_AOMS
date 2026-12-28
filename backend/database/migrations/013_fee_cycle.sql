-- Kỳ thu của khoản phí: mỗi tháng một lần hoặc mỗi tuần một lần (vẫn gộp vào hóa đơn tháng).
ALTER TABLE khoan_phi
    ADD COLUMN chu_ky VARCHAR(10) NOT NULL DEFAULT 'THANG'
        CHECK (chu_ky IN ('THANG', 'TUAN'));
