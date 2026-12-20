-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.nguoi_dung (
  id integer NOT NULL DEFAULT nextval('nguoi_dung_id_seq'::regclass),
  email character varying NOT NULL UNIQUE,
  mat_khau_hash character varying NOT NULL,
  ho_ten character varying NOT NULL,
  sdt character varying,
  vai_tro character varying NOT NULL CHECK (vai_tro::text = ANY (ARRAY['QUAN_LY'::character varying, 'CU_DAN'::character varying]::text[])),
  CONSTRAINT nguoi_dung_pkey PRIMARY KEY (id)
);
CREATE TABLE public.toa_nha (
  id integer NOT NULL DEFAULT nextval('toa_nha_id_seq'::regclass),
  ten character varying NOT NULL,
  dia_chi text,
  CONSTRAINT toa_nha_pkey PRIMARY KEY (id)
);
CREATE TABLE public.can_ho (
  id integer NOT NULL DEFAULT nextval('can_ho_id_seq'::regclass),
  toa_nha_id integer NOT NULL,
  ma_can_ho character varying NOT NULL,
  dien_tich numeric NOT NULL CHECK (dien_tich > 0::numeric),
  CONSTRAINT can_ho_pkey PRIMARY KEY (id),
  CONSTRAINT can_ho_toa_nha_id_fkey FOREIGN KEY (toa_nha_id) REFERENCES public.toa_nha(id)
);
CREATE TABLE public.cu_dan (
  id integer NOT NULL DEFAULT nextval('cu_dan_id_seq'::regclass),
  nguoi_dung_id integer,
  can_ho_id integer,
  vai_tro_cu_dan character varying NOT NULL CHECK (vai_tro_cu_dan::text = ANY (ARRAY['CHU_SO_HUU'::character varying, 'NGUOI_THUE'::character varying]::text[])),
  bat_dau date NOT NULL,
  ket_thuc date,
  CONSTRAINT cu_dan_pkey PRIMARY KEY (id),
  CONSTRAINT cu_dan_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id),
  CONSTRAINT cu_dan_can_ho_id_fkey FOREIGN KEY (can_ho_id) REFERENCES public.can_ho(id)
);
CREATE TABLE public.khoan_phi (
  id integer NOT NULL DEFAULT nextval('khoan_phi_id_seq'::regclass),
  toa_nha_id integer,
  ten character varying NOT NULL,
  cach_tinh character varying NOT NULL,
  don_gia numeric NOT NULL,
  CONSTRAINT khoan_phi_pkey PRIMARY KEY (id),
  CONSTRAINT khoan_phi_toa_nha_id_fkey FOREIGN KEY (toa_nha_id) REFERENCES public.toa_nha(id)
);
CREATE TABLE public.hoa_don_phi (
  id integer NOT NULL DEFAULT nextval('hoa_don_phi_id_seq'::regclass),
  can_ho_id integer NOT NULL,
  thang character varying NOT NULL,
  tong_tien numeric NOT NULL DEFAULT 0,
  han_nop date NOT NULL,
  trang_thai character varying DEFAULT 'CHUA_THANH_TOAN'::character varying CHECK (trang_thai::text = ANY (ARRAY['CHUA_THANH_TOAN'::character varying, 'CHO_DUYET'::character varying, 'DA_THANH_TOAN'::character varying, 'QUA_HAN'::character varying]::text[])),
  CONSTRAINT hoa_don_phi_pkey PRIMARY KEY (id),
  CONSTRAINT hoa_don_phi_can_ho_id_fkey FOREIGN KEY (can_ho_id) REFERENCES public.can_ho(id)
);
CREATE TABLE public.chi_tiet_hoa_don (
  id integer NOT NULL DEFAULT nextval('chi_tiet_hoa_don_id_seq'::regclass),
  hoa_don_id integer,
  khoan_phi_id integer,
  ten_khoan character varying NOT NULL,
  so_luong numeric NOT NULL,
  don_gia numeric NOT NULL,
  thanh_tien numeric NOT NULL,
  CONSTRAINT chi_tiet_hoa_don_pkey PRIMARY KEY (id),
  CONSTRAINT chi_tiet_hoa_don_khoan_phi_id_fkey FOREIGN KEY (khoan_phi_id) REFERENCES public.khoan_phi(id),
  CONSTRAINT chi_tiet_hoa_don_hoa_don_id_fkey FOREIGN KEY (hoa_don_id) REFERENCES public.hoa_don_phi(id)
);
CREATE TABLE public.schema_migrations (
  version character varying NOT NULL,
  applied_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT schema_migrations_pkey PRIMARY KEY (version)
);
CREATE TABLE public.thanh_toan (
  id integer NOT NULL DEFAULT nextval('thanh_toan_id_seq'::regclass),
  hoa_don_id integer NOT NULL,
  nguoi_dung_id integer NOT NULL,
  ma_giao_dich character varying NOT NULL UNIQUE,
  so_tien numeric NOT NULL CHECK (so_tien > 0::numeric),
  phuong_thuc character varying NOT NULL,
  trang_thai character varying NOT NULL DEFAULT 'CHO_DUYET'::character varying CHECK (trang_thai::text = ANY (ARRAY['CHO_DUYET'::character varying, 'DA_DUYET'::character varying, 'TU_CHOI'::character varying, 'THAT_BAI'::character varying]::text[])),
  ghi_chu text,
  tao_luc timestamp with time zone NOT NULL DEFAULT now(),
  cap_nhat_luc timestamp with time zone NOT NULL DEFAULT now(),
  duyet_boi integer,
  duyet_luc timestamp with time zone,
  CONSTRAINT thanh_toan_pkey PRIMARY KEY (id),
  CONSTRAINT thanh_toan_hoa_don_id_fkey FOREIGN KEY (hoa_don_id) REFERENCES public.hoa_don_phi(id),
  CONSTRAINT thanh_toan_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id),
  CONSTRAINT thanh_toan_duyet_boi_fkey FOREIGN KEY (duyet_boi) REFERENCES public.nguoi_dung(id)
);
CREATE TABLE public.bien_lai (
  id integer NOT NULL DEFAULT nextval('bien_lai_id_seq'::regclass),
  thanh_toan_id integer NOT NULL UNIQUE,
  hoa_don_id integer NOT NULL,
  so_bien_lai character varying NOT NULL UNIQUE,
  so_tien numeric NOT NULL CHECK (so_tien > 0::numeric),
  phat_hanh_luc timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT bien_lai_pkey PRIMARY KEY (id),
  CONSTRAINT bien_lai_thanh_toan_id_fkey FOREIGN KEY (thanh_toan_id) REFERENCES public.thanh_toan(id),
  CONSTRAINT bien_lai_hoa_don_id_fkey FOREIGN KEY (hoa_don_id) REFERENCES public.hoa_don_phi(id)
);