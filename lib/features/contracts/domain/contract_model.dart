import 'package:flutter_apt/core/utils/formatters.dart';

class ContractModel {
  final int id;
  final String maHopDong;
  final int canHoId;
  final String maCanHo;
  final int toaNhaId;
  final String tenToaNha;
  final int? nguoiChoThueId;
  final String? tenChuSoHuu;
  final int nguoiThueId;
  final String tenNguoiThue;
  final String? emailNguoiThue;
  final DateTime? ngayBatDau;
  final DateTime? ngayKetThuc;
  final double tienThue;
  final double tienDatCoc;
  final String? dieuKhoan;
  final String? tenBenChoThue;
  final String? sdtBenChoThue;
  final String? emailBenChoThue;
  final String? diaChiBenChoThue;
  final int ngayPhatHanh;
  final int ngayDenHan;
  final String trangThai;
  final DateTime? kyLuc;
  final DateTime? chamDutLuc;
  final String? lyDoChamDut;
  final String? pdfSha256;
  final int? pdfDungLuong;
  final DateTime? pdfTaiLenLuc;
  final int? chuSoHuuXacNhanBoi;
  final DateTime? chuSoHuuXacNhanLuc;
  final int? nguoiThueXacNhanBoi;
  final DateTime? nguoiThueXacNhanLuc;
  final bool pdfDaXacNhan;
  final DateTime? taoLuc;

  const ContractModel({
    required this.id,
    required this.maHopDong,
    required this.canHoId,
    required this.maCanHo,
    required this.toaNhaId,
    required this.tenToaNha,
    this.nguoiChoThueId,
    this.tenChuSoHuu,
    required this.nguoiThueId,
    required this.tenNguoiThue,
    this.emailNguoiThue,
    this.ngayBatDau,
    this.ngayKetThuc,
    required this.tienThue,
    this.tienDatCoc = 0,
    this.dieuKhoan,
    this.tenBenChoThue,
    this.sdtBenChoThue,
    this.emailBenChoThue,
    this.diaChiBenChoThue,
    this.ngayPhatHanh = 1,
    this.ngayDenHan = 10,
    required this.trangThai,
    this.kyLuc,
    this.chamDutLuc,
    this.lyDoChamDut,
    this.pdfSha256,
    this.pdfDungLuong,
    this.pdfTaiLenLuc,
    this.chuSoHuuXacNhanBoi,
    this.chuSoHuuXacNhanLuc,
    this.nguoiThueXacNhanBoi,
    this.nguoiThueXacNhanLuc,
    this.pdfDaXacNhan = false,
    this.taoLuc,
  });

  bool get isDraft => trangThai == 'NHAP';

  bool get isSigned => trangThai == 'DA_KY';

  bool get isTerminated => trangThai == 'DA_CHAM_DUT';

  bool get hasPdf =>
      (pdfSha256 != null && pdfSha256!.isNotEmpty) ||
      (pdfDungLuong != null && pdfDungLuong! > 0);

  bool get ownerConfirmed => chuSoHuuXacNhanLuc != null;

  bool get tenantConfirmed => nguoiThueXacNhanLuc != null;

  bool isOwner(int userId) => nguoiChoThueId == userId;

  bool isTenant(int userId) => nguoiThueId == userId;

  bool canUserConfirm(int userId) {
    if (!isDraft || !hasPdf) return false;
    if (isOwner(userId) && !ownerConfirmed) return true;
    if (isTenant(userId) && !tenantConfirmed) return true;
    return false;
  }

  bool hasUserConfirmed(int userId) {
    if (isOwner(userId)) return ownerConfirmed;
    if (isTenant(userId)) return tenantConfirmed;
    return false;
  }

  String userPartyLabel(int userId) {
    if (isOwner(userId)) return 'Chủ sở hữu (Bên cho thuê)';
    if (isTenant(userId)) return 'Người thuê';
    return 'Bên liên quan';
  }

  int? daysUntilExpiryAt(DateTime now) {
    if (!isSigned || ngayKetThuc == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(ngayKetThuc!.year, ngayKetThuc!.month, ngayKetThuc!.day);
    return end.difference(today).inDays;
  }

  bool isExpiringSoonAt(DateTime now, {int withinDays = 30}) {
    final days = daysUntilExpiryAt(now);
    return days != null && days >= 0 && days <= withinDays;
  }

  bool get isExpiringSoon => isExpiringSoonAt(DateTime.now());

  String get formattedPdfSize {
    final bytes = pdfDungLuong;
    if (bytes == null || bytes <= 0) return '—';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory ContractModel.fromJson(Map<String, dynamic> json) {
    final id = parseInt(json['id']);
    final rawCode = json['maHopDong']?.toString().trim();
    final code = (rawCode != null && rawCode.isNotEmpty)
        ? rawCode
        : 'HD-${id.toString().padLeft(6, '0')}';

    return ContractModel(
      id: id,
      maHopDong: code,
      canHoId: parseInt(json['canHoId']),
      maCanHo: (json['maCanHo'] ?? '').toString(),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: (json['tenToaNha'] ?? '').toString(),
      nguoiChoThueId: parseNullableInt(json['nguoiChoThueId']),
      tenChuSoHuu: json['tenChuSoHuu']?.toString(),
      nguoiThueId: parseInt(json['nguoiThueId']),
      tenNguoiThue: (json['tenNguoiThue'] ?? '').toString(),
      emailNguoiThue: json['emailNguoiThue']?.toString(),
      ngayBatDau: parseDateTime(json['ngayBatDau']),
      ngayKetThuc: parseDateTime(json['ngayKetThuc']),
      tienThue: parseDouble(json['tienThue']),
      tienDatCoc: parseDouble(json['tienDatCoc']),
      dieuKhoan: json['dieuKhoan']?.toString(),
      tenBenChoThue: json['tenBenChoThue']?.toString(),
      sdtBenChoThue: json['sdtBenChoThue']?.toString(),
      emailBenChoThue: json['emailBenChoThue']?.toString(),
      diaChiBenChoThue: json['diaChiBenChoThue']?.toString(),
      ngayPhatHanh: parseInt(json['ngayPhatHanh'], fallback: 1),
      ngayDenHan: parseInt(json['ngayDenHan'], fallback: 10),
      trangThai: (json['trangThai'] ?? '').toString(),
      kyLuc: parseDateTime(json['kyLuc']),
      chamDutLuc: parseDateTime(json['chamDutLuc']),
      lyDoChamDut: json['lyDoChamDut']?.toString(),
      pdfSha256: json['pdfSha256']?.toString(),
      pdfDungLuong: parseNullableInt(json['pdfDungLuong']),
      pdfTaiLenLuc: parseDateTime(json['pdfTaiLenLuc']),
      chuSoHuuXacNhanBoi: parseNullableInt(json['chuSoHuuXacNhanBoi']),
      chuSoHuuXacNhanLuc: parseDateTime(json['chuSoHuuXacNhanLuc']),
      nguoiThueXacNhanBoi: parseNullableInt(json['nguoiThueXacNhanBoi']),
      nguoiThueXacNhanLuc: parseDateTime(json['nguoiThueXacNhanLuc']),
      pdfDaXacNhan: json['pdfDaXacNhan'] == true,
      taoLuc: parseDateTime(json['taoLuc']),
    );
  }
}
