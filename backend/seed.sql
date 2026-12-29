-- Dữ liệu mẫu AOMS: 2 tòa nhà, 120 căn hộ, 150 cư dân, hóa đơn 6 tháng gần nhất,
-- 80 sự cố và 200 lượt đặt tiện ích. Chạy một lần sau schema.sql (hoặc sau npm run migrate).
-- Mọi ngày tính theo hôm chạy nên dữ liệu luôn mới. Không dùng cho hệ thống thật.
--
-- Tài khoản (mật khẩu chung AomsTest123!):
--   quanly@example.com                          ban quản lý
--   kythuat1@example.com … kythuat4             tổ kỹ thuật
--   cudan001@example.com … cudan120             chủ sở hữu, mỗi người một căn
--   cudan121@example.com … cudan150             người thuê, có hợp đồng
BEGIN;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM nguoi_dung WHERE email = 'quanly@example.com') THEN
        RAISE EXCEPTION 'Dữ liệu mẫu đã có sẵn, không nạp lần hai.';
    END IF;
END $$;

-- ===== Mốc thời gian: 6 tháng, tháng thứ 6 là tháng hiện tại =====
CREATE TEMP TABLE s_ngay ON COMMIT DROP AS
SELECT (NOW() AT TIME ZONE 'Asia/Ho_Chi_Minh')::date AS hom_nay;

CREATE TEMP TABLE s_thang ON COMMIT DROP AS
SELECT m, (date_trunc('month', hom_nay) - make_interval(months => 6 - m))::date AS ngay_dau,
       to_char(date_trunc('month', hom_nay) - make_interval(months => 6 - m), 'YYYY-MM') AS thang
FROM s_ngay, generate_series(1, 6) AS m;

-- ===== Tài khoản =====
INSERT INTO nguoi_dung (email, mat_khau_hash, ho_ten, sdt, vai_tro)
SELECT email, '$2b$10$2hsFN69ymhM576k42.UjcOc00dg2ImVhJ.C5Xi6ez/Y9aZ9.TAIsi', ho_ten, sdt, vai_tro
FROM (
    SELECT 'quanly@example.com' AS email, 'Nguyễn Minh Quản' AS ho_ten, '0900000001' AS sdt, 'QUAN_LY' AS vai_tro
    UNION ALL
    SELECT 'kythuat' || k || '@example.com',
           (ARRAY['Trần Văn Điện', 'Lê Hoàng Nước', 'Phạm Quốc Thang', 'Võ Thành Cơ'])[k],
           '090000001' || k, 'KY_THUAT'
    FROM generate_series(1, 4) AS k
    UNION ALL
    SELECT 'cudan' || lpad(k::text, 3, '0') || '@example.com',
           (ARRAY['Nguyễn', 'Trần', 'Lê', 'Phạm', 'Hoàng', 'Huỳnh', 'Võ', 'Đặng', 'Bùi', 'Đỗ'])[k % 10 + 1] || ' '
           || (ARRAY['Minh', 'Thị', 'Quốc', 'Ngọc', 'Gia', 'Thanh', 'Hải'])[k % 7 + 1] || ' '
           || (ARRAY['An', 'Bình', 'Châu', 'Dũng', 'Giang', 'Hà', 'Khánh', 'Lan', 'Nam', 'Phúc', 'Trang'])[k % 11 + 1],
           '0910000' || lpad(k::text, 3, '0'), 'CU_DAN'
    FROM generate_series(1, 150) AS k
) AS tai_khoan;

CREATE TEMP TABLE s_quan_ly ON COMMIT DROP AS
SELECT id FROM nguoi_dung WHERE email = 'quanly@example.com';

CREATE TEMP TABLE s_ky_thuat ON COMMIT DROP AS
SELECT substr(email, 8, 1)::int AS k, id FROM nguoi_dung WHERE email LIKE 'kythuat_@example.com';

CREATE TEMP TABLE s_cu_dan ON COMMIT DROP AS
SELECT substr(email, 6, 3)::int AS k, id, ho_ten, sdt, email FROM nguoi_dung WHERE email LIKE 'cudan___@example.com';

-- ===== 2 tòa × 12 tầng × 5 căn =====
CREATE TEMP TABLE s_toa (t INT, id INT) ON COMMIT DROP;
WITH moi AS (
    INSERT INTO toa_nha (ten, dia_chi)
    VALUES ('Tòa Hoa Sen', '12 Nguyễn Văn Mẫu, Quận 7, TP.HCM'),
           ('Tòa Hoa Mai', '14 Nguyễn Văn Mẫu, Quận 7, TP.HCM')
    RETURNING id, ten
)
INSERT INTO s_toa SELECT CASE ten WHEN 'Tòa Hoa Sen' THEN 1 ELSE 2 END, id FROM moi;

INSERT INTO can_ho (toa_nha_id, ma_can_ho, dien_tich, tang, so_phong_ngu, so_phong_tam, huong)
SELECT toa.id, 'S' || t || '-' || lpad(tang::text, 2, '0') || lpad(so::text, 2, '0'),
       (ARRAY[48.5, 62, 75.3, 88, 105.6])[so], tang,
       (ARRAY[1, 2, 2, 3, 3])[so], (ARRAY[1, 1, 2, 2, 2])[so],
       (ARRAY['Đông', 'Tây', 'Nam', 'Bắc', 'Đông Nam'])[so]
FROM s_toa AS toa, generate_series(1, 12) AS tang, generate_series(1, 5) AS so;

-- n = 1..60 là tòa 1, 61..120 là tòa 2; căn n do cư dân thứ n làm chủ, 30 căn có thêm người thuê.
CREATE TEMP TABLE s_can ON COMMIT DROP AS
SELECT can.*, chu.id AS chu_id, thue.id AS thue_id, COALESCE(thue.id, chu.id) AS nguoi_tra_id
FROM (
    SELECT ((toa.t - 1) * 60 + (c.tang - 1) * 5 + right(c.ma_can_ho, 2)::int) AS n,
           c.id, c.ma_can_ho, c.dien_tich, toa.t, toa.id AS toa_id
    FROM can_ho c JOIN s_toa toa ON toa.id = c.toa_nha_id
) AS can
JOIN s_cu_dan chu ON chu.k = can.n
LEFT JOIN s_cu_dan thue ON thue.k > 120 AND can.n = (thue.k - 120) * 4;

INSERT INTO cu_dan (nguoi_dung_id, can_ho_id, vai_tro_cu_dan, bat_dau)
SELECT chu_id, id, 'CHU_SO_HUU', hom_nay - 700 - n FROM s_can, s_ngay
UNION ALL
SELECT s_can.thue_id, s_can.id, 'NGUOI_THUE', s_thang.ngay_dau FROM s_can, s_thang WHERE thue_id IS NOT NULL AND m = 1;

INSERT INTO hop_dong_thue (can_ho_id, nguoi_thue_id, nguoi_cho_thue_id, ngay_bat_dau, ngay_ket_thuc, tien_thue,
                           tien_dat_coc, ngay_phat_hanh, ngay_den_han, trang_thai, ky_luc, tao_boi, ky_boi, dieu_khoan,
                           ten_ben_cho_thue, sdt_ben_cho_thue, email_ben_cho_thue, dia_chi_ben_cho_thue)
SELECT c.id, c.thue_id, c.chu_id, th.ngay_dau, (th.ngay_dau + INTERVAL '2 years')::date - 1,
       round(c.dien_tich * 150000, -5), round(c.dien_tich * 150000, -5) * 2, 1, 10, 'DA_KY',
       th.ngay_dau - INTERVAL '3 days', ql.id, ql.id, 'Trả tiền thuê trước ngày 10 hằng tháng.',
       chu.ho_ten, chu.sdt, chu.email, 'Căn hộ ' || c.ma_can_ho
FROM s_can c JOIN s_cu_dan chu ON chu.id = c.chu_id, s_thang th, s_quan_ly ql
WHERE c.thue_id IS NOT NULL AND th.m = 1;

-- ===== Khoản phí và số lượng thật =====
INSERT INTO khoan_phi (toa_nha_id, ten, cach_tinh, don_gia)
SELECT toa.id, phi.ten, phi.cach_tinh, phi.don_gia + CASE WHEN phi.cach_tinh = 'THEO_M2' THEN toa.t * 500 ELSE 0 END
FROM s_toa AS toa, (VALUES
    ('Phí quản lý', 'THEO_M2', 7000),
    ('Quỹ bảo trì', 'THEO_M2', 1500),
    ('Vệ sinh chung', 'CO_DINH', 50000),
    ('Nước sinh hoạt (m³)', 'THEO_SO_LUONG', 12000),
    ('Gửi xe máy', 'THEO_SO_LUONG', 100000),
    ('Gửi ô tô', 'THEO_SO_LUONG', 1200000)
) AS phi (ten, cach_tinh, don_gia);

-- Nước nhập từng tháng; số xe nhập một lần ở tháng đầu, các tháng sau tự dùng lại.
INSERT INTO so_luong_phi (khoan_phi_id, can_ho_id, thang, so_luong)
SELECT kp.id, c.id, th.thang,
       CASE
           WHEN kp.ten LIKE 'Nước%' THEN 8 + (c.n * 7 + th.m * 3) % 15
           WHEN kp.ten = 'Gửi xe máy' THEN c.n % 3
           ELSE CASE WHEN c.n % 6 = 0 THEN 1 ELSE 0 END
       END
FROM khoan_phi kp JOIN s_can c ON c.toa_id = kp.toa_nha_id, s_thang th
WHERE kp.cach_tinh = 'THEO_SO_LUONG' AND (kp.ten LIKE 'Nước%' OR th.m = 1);

-- ===== Hóa đơn 6 tháng: tạo hóa đơn, thêm dòng, cộng tiền rồi mới ghi thanh toán =====
INSERT INTO hoa_don_phi (can_ho_id, hop_dong_id, thang, han_nop, ngay_phat_hanh, nguon_phat_hanh)
SELECT c.id, hd.id, th.thang, th.ngay_dau + CASE WHEN hd.id IS NULL THEN 14 ELSE 9 END, th.ngay_dau,
       CASE WHEN hd.id IS NULL THEN 'THU_CONG' ELSE 'TU_DONG' END
FROM s_can c LEFT JOIN hop_dong_thue hd ON hd.can_ho_id = c.id, s_thang th;

INSERT INTO chi_tiet_hoa_don (hoa_don_id, khoan_phi_id, ten_khoan, so_luong, don_gia, thanh_tien, loai_dong)
SELECT h.id, NULL, 'Tiền thuê căn hộ - ' || h.thang, 1, hd.tien_thue, hd.tien_thue, 'TIEN_THUE'
FROM hoa_don_phi h JOIN s_can c ON c.id = h.can_ho_id JOIN hop_dong_thue hd ON hd.id = h.hop_dong_id
UNION ALL
SELECT h.id, kp.id, kp.ten, sl.so_luong, kp.don_gia, round(sl.so_luong * kp.don_gia, 2), 'KHOAN_PHI'
FROM hoa_don_phi h
JOIN s_can c ON c.id = h.can_ho_id
JOIN khoan_phi kp ON kp.toa_nha_id = c.toa_id
CROSS JOIN LATERAL (
    SELECT CASE kp.cach_tinh
        WHEN 'THEO_M2' THEN c.dien_tich
        WHEN 'CO_DINH' THEN 1
        ELSE (SELECT q.so_luong FROM so_luong_phi q
              WHERE q.khoan_phi_id = kp.id AND q.can_ho_id = c.id AND q.thang <= h.thang
              ORDER BY q.thang DESC LIMIT 1)
    END AS so_luong
) AS sl
WHERE sl.so_luong > 0;

UPDATE hoa_don_phi h
SET tong_tien = ct.tong
FROM (SELECT hoa_don_id, SUM(thanh_tien) AS tong FROM chi_tiet_hoa_don GROUP BY hoa_don_id) AS ct
WHERE ct.hoa_don_id = h.id AND h.can_ho_id IN (SELECT id FROM s_can);

-- Đã trả / chờ duyệt / còn nợ. Căn chia hết cho 17 nợ 3 tháng, chia hết cho 11 nợ 2 tháng.
CREATE TEMP TABLE s_tra ON COMMIT DROP AS
SELECT h.id AS hoa_don_id, h.tong_tien, h.thang, th.m, c.n, c.nguoi_tra_id,
       LEAST(NOW(), (th.ngay_dau + 1 + c.n % 12 + TIME '09:30') AT TIME ZONE 'Asia/Ho_Chi_Minh') AS luc,
       CASE WHEN c.n % 3 = 0 THEN 'TIEN_MAT' ELSE 'CHUYEN_KHOAN' END AS phuong_thuc,
       CASE WHEN th.m = 6 AND c.n % 10 IN (5, 6) THEN 'CHO_XAC_NHAN' ELSE 'DA_DUYET' END AS trang_thai
FROM hoa_don_phi h JOIN s_can c ON c.id = h.can_ho_id JOIN s_thang th ON th.thang = h.thang
WHERE NOT (c.n % 17 = 0 AND th.m >= 4)
  AND NOT (c.n % 11 = 0 AND th.m >= 5)
  AND NOT (th.m = 6 AND c.n % 10 >= 7);

INSERT INTO thanh_toan (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai, ghi_chu,
                        tao_luc, cap_nhat_luc, duyet_boi, duyet_luc)
SELECT s.hoa_don_id, s.nguoi_tra_id, 'SAI-' || s.hoa_don_id, s.tong_tien, 'CHUYEN_KHOAN', 'TU_CHOI',
       'Nội dung chuyển khoản không khớp', s.luc, s.luc, ql.id, s.luc
FROM s_tra s, s_quan_ly ql
WHERE s.n % 13 = 0 AND s.m = 3;

INSERT INTO thanh_toan (hoa_don_id, nguoi_dung_id, ma_giao_dich, so_tien, phuong_thuc, trang_thai,
                        tao_luc, cap_nhat_luc, duyet_boi, duyet_luc)
SELECT s.hoa_don_id, s.nguoi_tra_id, 'GD-' || replace(s.thang, '-', '') || '-' || s.hoa_don_id, s.tong_tien,
       s.phuong_thuc, s.trang_thai, s.luc, s.luc,
       CASE WHEN s.trang_thai = 'DA_DUYET' THEN ql.id END,
       CASE WHEN s.trang_thai = 'DA_DUYET' THEN LEAST(NOW(), s.luc + INTERVAL '3 hours') END
FROM s_tra s, s_quan_ly ql;

INSERT INTO bien_lai (thanh_toan_id, hoa_don_id, so_bien_lai, so_tien, phat_hanh_luc)
SELECT tt.id, tt.hoa_don_id, 'BL-' || to_char(tt.duyet_luc, 'YYYYMMDD') || '-' || tt.id, tt.so_tien, tt.duyet_luc
FROM thanh_toan tt JOIN s_tra s ON s.hoa_don_id = tt.hoa_don_id
WHERE tt.trang_thai = 'DA_DUYET';

SELECT cap_nhat_hoa_don_qua_han();

-- ===== 80 sự cố trong khoảng 6 tháng =====
CREATE TEMP TABLE s_su_co ON COMMIT DROP AS
SELECT i, c.id AS can_ho_id, c.nguoi_tra_id AS nguoi_bao_id, ma.*,
       NOW() - (81 - i) * INTERVAL '53 hours' AS luc,
       make_interval(hours => 6 + (i * 5) % 60) AS xu_ly_trong,
       CASE WHEN i > 72 THEN 'MOI' WHEN i > 64 THEN 'DA_TIEP_NHAN' WHEN i > 52 THEN 'DANG_XU_LY'
            WHEN i > 35 THEN 'DA_HOAN_TAT' ELSE 'DA_DONG' END AS trang_thai
FROM generate_series(1, 80) AS i
JOIN s_can c ON c.n = (i * 7) % 120 + 1
JOIN (VALUES
    (0, 'Rò nước trần nhà tắm', 'Nước nhỏ giọt liên tục từ trần nhà tắm.', 'Nước', 'CAN_HO'),
    (1, 'Đèn hành lang không sáng', 'Hai bóng đèn trước thang máy bị tắt.', 'Điện', 'HANH_LANG'),
    (2, 'Thang máy kêu to', 'Thang số 2 rung và kêu khi đi lên.', 'Thang máy', 'HANH_LANG'),
    (3, 'Hầm xe đọng nước', 'Khu B của hầm xe đọng nước sau mưa.', 'Nước', 'HAM_XE'),
    (4, 'Mất điện trong căn hộ', 'Cầu dao tổng bị ngắt, bật lại không được.', 'Điện', 'CAN_HO'),
    (5, 'Cửa thoát hiểm khó đóng', 'Cửa thoát hiểm bị kẹt, không khép kín.', 'An ninh', 'HANH_LANG'),
    (6, 'Ghế đá khu sân chơi bị gãy', 'Ghế gãy một chân, trẻ em dễ té.', 'Khác', 'KHAC')
) AS ma (loai, tieu_de, mo_ta, danh_muc, vi_tri) ON ma.loai = i % 7;

ALTER TABLE s_su_co ADD COLUMN id INT;
UPDATE s_su_co SET id = nextval(pg_get_serial_sequence('su_co', 'id'));

INSERT INTO su_co (id, nguoi_dung_id, can_ho_id, tieu_de, mo_ta, danh_muc, vi_tri, trang_thai,
                   tao_luc, cap_nhat_luc, hoan_tat_luc)
SELECT id, nguoi_bao_id, can_ho_id, tieu_de, mo_ta, danh_muc, vi_tri, trang_thai, luc, luc + xu_ly_trong,
       CASE WHEN i <= 52 THEN luc + xu_ly_trong END
FROM s_su_co;

INSERT INTO phan_cong_su_co (su_co_id, nhan_vien_id, phan_cong_boi, phan_cong_luc)
SELECT s.id, kt.id, ql.id, s.luc + INTERVAL '2 hours'
FROM s_su_co s JOIN s_ky_thuat kt ON kt.k = s.i % 4 + 1, s_quan_ly ql
WHERE s.i <= 68;

INSERT INTO lich_su_su_co (su_co_id, nguoi_dung_id, hanh_dong, trang_thai_cu, trang_thai_moi, tao_luc)
SELECT s.id, CASE buoc.ai WHEN 'CU_DAN' THEN s.nguoi_bao_id WHEN 'QUAN_LY' THEN ql.id ELSE kt.id END,
       buoc.hanh_dong, buoc.cu, buoc.moi,
       s.luc + CASE buoc.stt WHEN 5 THEN s.xu_ly_trong WHEN 6 THEN s.xu_ly_trong + INTERVAL '5 hours'
                             ELSE (buoc.stt - 1) * INTERVAL '1 hour' END
FROM s_su_co s JOIN s_ky_thuat kt ON kt.k = s.i % 4 + 1, s_quan_ly ql, (VALUES
    (1, 80, 'CU_DAN', 'TAO_MOI', NULL, 'MOI'),
    (2, 72, 'QUAN_LY', 'TIEP_NHAN', 'MOI', 'DA_TIEP_NHAN'),
    (3, 68, 'QUAN_LY', 'PHAN_CONG', 'DA_TIEP_NHAN', 'DA_TIEP_NHAN'),
    (4, 64, 'KY_THUAT', 'CAP_NHAT_TRANG_THAI', 'DA_TIEP_NHAN', 'DANG_XU_LY'),
    (5, 52, 'KY_THUAT', 'CAP_NHAT_TRANG_THAI', 'DANG_XU_LY', 'DA_HOAN_TAT'),
    (6, 35, 'CU_DAN', 'DANH_GIA', 'DA_HOAN_TAT', 'DA_DONG')
) AS buoc (stt, den_i, ai, hanh_dong, cu, moi)
WHERE s.i <= buoc.den_i
ORDER BY s.i, buoc.stt;

INSERT INTO danh_gia_su_co (su_co_id, nguoi_dung_id, diem, nhan_xet, tao_luc)
SELECT id, nguoi_bao_id, (ARRAY[5, 4, 5, 3, 4])[i % 5 + 1],
       (ARRAY['Xử lý nhanh', 'Ổn', 'Nhân viên nhiệt tình', 'Hơi lâu', 'Tốt'])[i % 5 + 1],
       luc + xu_ly_trong + INTERVAL '5 hours'
FROM s_su_co WHERE i <= 35;

-- ===== Tiện ích: 3 loại mỗi tòa, 2 khung giờ mỗi ngày, 200 lượt đặt =====
INSERT INTO tien_ich (toa_nha_id, ten, mo_ta, suc_chua)
SELECT toa.id, ti.ten, ti.mo_ta, ti.suc_chua
FROM s_toa AS toa, (VALUES
    ('Hồ bơi', 'Mang đồ bơi, tắm tráng trước khi xuống hồ.', 30),
    ('Phòng gym', 'Mang giày thể thao và khăn cá nhân.', 15),
    ('Phòng sinh hoạt cộng đồng', 'Dọn dẹp sau khi dùng.', 40)
) AS ti (ten, mo_ta, suc_chua);

INSERT INTO khung_gio_tien_ich (tien_ich_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi)
SELECT ti.id, (hom_nay + ngay + gio) AT TIME ZONE 'Asia/Ho_Chi_Minh',
       (hom_nay + ngay + gio + INTERVAL '2 hours') AT TIME ZONE 'Asia/Ho_Chi_Minh', ti.suc_chua, 4
FROM tien_ich ti JOIN s_toa toa ON toa.id = ti.toa_nha_id, s_ngay,
     generate_series(-30, 7) AS ngay, (VALUES (TIME '07:00'), (TIME '17:00')) AS ca (gio);

INSERT INTO dat_tien_ich (khung_gio_id, nguoi_dung_id, can_ho_id, so_luong, trang_thai, tao_luc, huy_luc)
SELECT kg.id, c.nguoi_tra_id, c.id, 1 + b % 2, CASE WHEN b % 12 = 0 THEN 'DA_HUY' ELSE 'DA_DAT' END,
       LEAST(NOW(), kg.bat_dau - INTERVAL '1 day'),
       CASE WHEN b % 12 = 0 THEN LEAST(NOW(), kg.bat_dau - INTERVAL '5 hours') END
FROM generate_series(1, 200) AS b
JOIN s_can c ON c.n = (b * 13) % 120 + 1
JOIN tien_ich ti ON ti.toa_nha_id = c.toa_id
    AND ti.ten = CASE WHEN b % 10 < 5 THEN 'Hồ bơi' WHEN b % 10 < 8 THEN 'Phòng gym' ELSE 'Phòng sinh hoạt cộng đồng' END,
s_ngay
JOIN khung_gio_tien_ich kg ON TRUE
WHERE kg.tien_ich_id = ti.id
  AND kg.bat_dau = (hom_nay - 30 + (b * 7) % 38 + CASE WHEN b % 3 = 0 THEN TIME '07:00' ELSE TIME '17:00' END)
                   AT TIME ZONE 'Asia/Ho_Chi_Minh';

-- ===== Dịch vụ, thang máy chuyển đồ, khách thăm, thông báo =====
INSERT INTO dich_vu (toa_nha_id, ma_dich_vu, ten, nhom, mo_ta, don_gia, thoi_luong_phut)
SELECT toa.id, dv.*
FROM s_toa AS toa, (VALUES
    ('VE_SINH', 'Vệ sinh căn hộ', 'Vệ sinh', 'Lau dọn trọn gói căn hộ.', 300000, 120),
    ('MAY_LANH', 'Bảo trì máy lạnh', 'Sửa chữa', 'Vệ sinh và kiểm tra gas một máy.', 200000, 60)
) AS dv (ma, ten, nhom, mo_ta, don_gia, phut);

INSERT INTO khung_gio_dich_vu (dich_vu_id, bat_dau, ket_thuc, suc_chua, gioi_han_moi_nguoi)
SELECT dv.id, bat_dau, bat_dau + make_interval(mins => dv.thoi_luong_phut), 3, 1
FROM dich_vu dv JOIN s_toa toa ON toa.id = dv.toa_nha_id, s_ngay, generate_series(1, 7) AS ngay,
     LATERAL (SELECT (hom_nay + ngay + TIME '09:00') AT TIME ZONE 'Asia/Ho_Chi_Minh' AS bat_dau) AS gio;

INSERT INTO dang_ky_dich_vu (nguoi_dung_id, can_ho_id, ten_dich_vu, mo_ta, trang_thai, duyet_boi, duyet_luc, tao_luc)
SELECT c.nguoi_tra_id, c.id, (ARRAY['Làm thẻ gửi xe', 'Thêm thẻ thang máy'])[k % 2 + 1], 'Cần thêm một thẻ',
       CASE WHEN k > 4 THEN 'CHO_DUYET' ELSE 'DA_DUYET' END,
       CASE WHEN k <= 4 THEN ql.id END, CASE WHEN k <= 4 THEN NOW() - (9 - k) * INTERVAL '1 day' END,
       NOW() - (10 - k) * INTERVAL '1 day'
FROM generate_series(1, 8) AS k JOIN s_can c ON c.n = k * 14, s_quan_ly ql;

INSERT INTO dang_ky_thang_may (nguoi_dung_id, can_ho_id, ngay_chuyen, gio_bat_dau, gio_ket_thuc, ghi_chu,
                               trang_thai, duyet_boi, duyet_luc, tao_luc)
SELECT c.nguoi_tra_id, c.id, hom_nay + k - 6, TIME '08:00', TIME '10:00', 'Chuyển đồ nội thất',
       CASE WHEN k > 8 THEN 'CHO_DUYET' ELSE 'DA_DUYET' END,
       CASE WHEN k <= 8 THEN ql.id END, CASE WHEN k <= 8 THEN NOW() - (13 - k) * INTERVAL '1 day' END,
       NOW() - (14 - k) * INTERVAL '1 day'
FROM generate_series(1, 12) AS k JOIN s_can c ON c.n = k * 9, s_ngay, s_quan_ly ql;

INSERT INTO khach_tham (nguoi_dung_id, can_ho_id, ten_khach, giay_to, bat_dau, ket_thuc, trang_thai, tao_luc)
SELECT c.nguoi_tra_id, c.id, 'Khách ' || (ARRAY['Hùng', 'Mai', 'Tuấn', 'Linh', 'Sơn'])[k % 5 + 1],
       '0790' || lpad((k * 7919)::text, 8, '0'), bat_dau, bat_dau + INTERVAL '3 hours',
       CASE WHEN ngay < 0 THEN 'DA_RA' WHEN ngay = 0 THEN 'DA_VAO' ELSE 'DA_DANG_KY' END,
       LEAST(NOW(), bat_dau - INTERVAL '1 day')
FROM generate_series(1, 24) AS k JOIN s_can c ON c.n = k * 5, s_ngay,
     LATERAL (SELECT k / 2 - 9 AS ngay) AS d,
     LATERAL (SELECT (hom_nay + ngay + TIME '09:00') AT TIME ZONE 'Asia/Ho_Chi_Minh' AS bat_dau) AS gio;

WITH moi AS (
    INSERT INTO thong_bao (nguoi_dung_tao, tieu_de, noi_dung, pham_vi, toa_nha_id, tao_luc)
    SELECT ql.id, tb.tieu_de, tb.noi_dung, CASE WHEN toa.id IS NULL THEN 'TOAN_KHU' ELSE 'TOA_NHA' END, toa.id,
           NOW() - tb.truoc * INTERVAL '1 day'
    FROM s_quan_ly ql, (VALUES
        (20, NULL, 'Diễn tập phòng cháy chữa cháy', 'Chuông báo cháy sẽ reo lúc 9 giờ sáng thứ Bảy để diễn tập.'),
        (12, NULL, 'Họp cư dân quý này', 'Mời cư dân họp lúc 19 giờ Chủ nhật tại phòng sinh hoạt cộng đồng.'),
        (6, 1, 'Cắt nước để vệ sinh bể', 'Tòa Hoa Sen ngừng cấp nước từ 13 giờ đến 16 giờ thứ Tư.'),
        (3, 2, 'Cắt điện bảo trì', 'Tòa Hoa Mai ngừng cấp điện từ 8 giờ đến 10 giờ thứ Sáu.'),
        (1, NULL, 'Thông báo phí tháng này', 'Hóa đơn tháng này đã phát hành, vui lòng thanh toán đúng hạn.')
    ) AS tb (truoc, t, tieu_de, noi_dung)
    LEFT JOIN s_toa toa ON toa.t = tb.t
    RETURNING id, toa_nha_id, tao_luc
)
INSERT INTO thong_bao_nguoi_nhan (thong_bao_id, nguoi_dung_id, da_doc_luc)
SELECT DISTINCT ON (moi.id, cd.nguoi_dung_id) moi.id, cd.nguoi_dung_id,
       CASE WHEN c.n % 3 > 0 THEN moi.tao_luc + INTERVAL '4 hours' END
FROM moi JOIN s_can c ON moi.toa_nha_id IS NULL OR moi.toa_nha_id = c.toa_id
JOIN cu_dan cd ON cd.can_ho_id = c.id;

COMMIT;
