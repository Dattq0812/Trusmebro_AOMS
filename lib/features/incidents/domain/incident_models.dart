import 'dart:typed_data';

import 'package:flutter_apt/core/utils/formatters.dart';

const int maxIncidentPhotoBytes = 5 * 1024 * 1024;

/// Detects image MIME type directly from magic bytes matching backend
/// `src/utils/images.js` (`image/jpeg`, `image/png`, `image/webp`).
String? detectSupportedImageMime(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46 && // F
      bytes[8] == 0x57 && // W
      bytes[9] == 0x45 && // E
      bytes[10] == 0x42 && // B
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

class IncidentHistoryModel {
  final int id;
  final int nguoiDungId;
  final String nguoiDung;
  final String hanhDong;
  final String? trangThaiCu;
  final String trangThaiMoi;
  final String? ghiChu;
  final DateTime? taoLuc;

  const IncidentHistoryModel({
    required this.id,
    required this.nguoiDungId,
    required this.nguoiDung,
    required this.hanhDong,
    this.trangThaiCu,
    required this.trangThaiMoi,
    this.ghiChu,
    this.taoLuc,
  });

  String get hanhDongLabel => switch (hanhDong) {
        'TAO_MOI' => 'Tạo yêu cầu sự cố',
        'TIEP_NHAN' => 'Ban quản lý tiếp nhận',
        'PHAN_CONG' => 'Phân công kỹ thuật viên',
        'CAP_NHAT_TRANG_THAI' => 'Cập nhật tiến độ xử lý',
        'DANH_GIA' => 'Cư dân đánh giá & đóng sự cố',
        _ => hanhDong,
      };

  factory IncidentHistoryModel.fromJson(Map<String, dynamic> json) {
    return IncidentHistoryModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      nguoiDung: (json['nguoiDung'] ?? '').toString(),
      hanhDong: (json['hanhDong'] ?? '').toString(),
      trangThaiCu: json['trangThaiCu']?.toString(),
      trangThaiMoi: (json['trangThaiMoi'] ?? '').toString(),
      ghiChu: json['ghiChu']?.toString(),
      taoLuc: parseDateTime(json['taoLuc']),
    );
  }
}

class IncidentRatingModel {
  final int id;
  final int nguoiDungId;
  final int diem;
  final String? nhanXet;
  final DateTime? taoLuc;

  const IncidentRatingModel({
    required this.id,
    required this.nguoiDungId,
    required this.diem,
    this.nhanXet,
    this.taoLuc,
  });

  factory IncidentRatingModel.fromJson(Map<String, dynamic> json) {
    return IncidentRatingModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      diem: parseInt(json['diem']),
      nhanXet: json['nhanXet']?.toString(),
      taoLuc: parseDateTime(json['taoLuc']),
    );
  }
}

class IncidentModel {
  static const locationOptions = <(String, String)>[
    ('CAN_HO', 'Trong căn hộ'),
    ('HANH_LANG', 'Hành lang'),
    ('HAM_XE', 'Hầm xe'),
    ('KHAC', 'Khu vực khác'),
  ];

  final int id;
  final int nguoiDungId;
  final String? nguoiTao;
  final int canHoId;
  final String? maCanHo;
  final int? toaNhaId;
  final String? tenToaNha;
  final String tieuDe;
  final String moTa;
  final String? danhMuc;
  final String viTri;
  final String? anhUrl;
  final String trangThai;
  final DateTime? taoLuc;
  final DateTime? capNhatLuc;
  final DateTime? hoanTatLuc;
  final int? nhanVienId;
  final String? tenNhanVien;
  final List<IncidentHistoryModel> lichSu;
  final IncidentRatingModel? danhGia;

  const IncidentModel({
    required this.id,
    required this.nguoiDungId,
    this.nguoiTao,
    required this.canHoId,
    this.maCanHo,
    this.toaNhaId,
    this.tenToaNha,
    required this.tieuDe,
    required this.moTa,
    this.danhMuc,
    this.viTri = 'CAN_HO',
    this.anhUrl,
    required this.trangThai,
    this.taoLuc,
    this.capNhatLuc,
    this.hoanTatLuc,
    this.nhanVienId,
    this.tenNhanVien,
    this.lichSu = const [],
    this.danhGia,
  });

  bool get canRate => trangThai == 'DA_HOAN_TAT' && danhGia == null;

  bool get hasPhoto => anhUrl != null && anhUrl!.trim().isNotEmpty;

  bool get canUploadPhoto => trangThai == 'MOI';

  String get viTriLabel => switch (viTri) {
        'CAN_HO' => 'Trong căn hộ',
        'HANH_LANG' => 'Hành lang',
        'HAM_XE' => 'Hầm xe',
        'KHAC' => 'Khu vực khác',
        _ => viTri,
      };

  factory IncidentModel.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['lichSu'];
    final history = <IncidentHistoryModel>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map<String, dynamic>) {
          history.add(IncidentHistoryModel.fromJson(item));
        }
      }
    }

    final rawRating = json['danhGia'];
    final rating = rawRating is Map<String, dynamic>
        ? IncidentRatingModel.fromJson(rawRating)
        : null;

    return IncidentModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      nguoiTao: json['nguoiTao']?.toString(),
      canHoId: parseInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
      toaNhaId: parseNullableInt(json['toaNhaId']),
      tenToaNha: json['tenToaNha']?.toString(),
      tieuDe: (json['tieuDe'] ?? '').toString(),
      moTa: (json['moTa'] ?? '').toString(),
      danhMuc: json['danhMuc']?.toString(),
      viTri: (json['viTri'] ?? 'CAN_HO').toString(),
      anhUrl: json['anhUrl']?.toString(),
      trangThai: (json['trangThai'] ?? '').toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      capNhatLuc: parseDateTime(json['capNhatLuc']),
      hoanTatLuc: parseDateTime(json['hoanTatLuc']),
      nhanVienId: parseNullableInt(json['nhanVienId']),
      tenNhanVien: json['tenNhanVien']?.toString(),
      lichSu: history,
      danhGia: rating,
    );
  }
}
