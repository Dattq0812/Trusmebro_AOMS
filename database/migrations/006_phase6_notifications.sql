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
