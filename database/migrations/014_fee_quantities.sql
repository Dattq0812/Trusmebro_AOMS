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
