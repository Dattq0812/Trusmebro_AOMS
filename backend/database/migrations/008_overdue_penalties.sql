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
