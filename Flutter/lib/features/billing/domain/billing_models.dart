import 'package:flutter_apt/core/utils/formatters.dart';

class InvoiceLineItemModel {
  final int id;
  final int khoanPhiId;
  final String tenKhoan;
  final double soLuong;
  final double donGia;
  final double thanhTien;
  final String? loaiDong;

  const InvoiceLineItemModel({
    required this.id,
    required this.khoanPhiId,
    required this.tenKhoan,
    required this.soLuong,
    required this.donGia,
    required this.thanhTien,
    this.loaiDong,
  });

  bool get isPenalty => loaiDong == 'PHU_THU_QUA_HAN';

  factory InvoiceLineItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItemModel(
      id: parseInt(json['id']),
      khoanPhiId: parseInt(json['khoanPhiId']),
      tenKhoan: (json['tenKhoan'] ?? '').toString(),
      soLuong: parseDouble(json['soLuong']),
      donGia: parseDouble(json['donGia']),
      thanhTien: parseDouble(json['thanhTien']),
      loaiDong: json['loaiDong']?.toString(),
    );
  }
}

class InvoiceModel {
  final int id;
  final int canHoId;
  final String maCanHo;
  final int toaNhaId;
  final String tenToaNha;
  final String thang;
  final double tongTien;
  final DateTime? hanNop;
  final String trangThai;
  final int? hopDongId;
  final String nguonPhatHanh;
  final double? tienGoc;
  final double tienPhat;
  final int? serverOverdueDays;
  final int capCanhBao;
  final String? maCanhBao;
  final List<InvoiceLineItemModel> chiTiet;

  const InvoiceModel({
    required this.id,
    required this.canHoId,
    required this.maCanHo,
    required this.toaNhaId,
    required this.tenToaNha,
    required this.thang,
    required this.tongTien,
    this.hanNop,
    required this.trangThai,
    this.hopDongId,
    this.nguonPhatHanh = 'THU_CONG',
    this.tienGoc,
    this.tienPhat = 0,
    this.serverOverdueDays,
    this.capCanhBao = 0,
    this.maCanhBao,
    this.chiTiet = const [],
  });

  /// Unified status rule shared across Invoices, Debts, Detail, and Dashboard.
  /// - `DA_THANH_TOAN` stays paid.
  /// - `CHO_DUYET` stays pending approval (never flagged overdue while awaiting
  ///   management verification).
  /// - `CHUA_THANH_TOAN` becomes `QUA_HAN` once `hanNop` date is before today.
  String effectiveStatusAt(DateTime referenceDate) {
    if (trangThai == 'DA_THANH_TOAN') return 'DA_THANH_TOAN';
    if (trangThai == 'CHO_DUYET') return 'CHO_DUYET';
    if (trangThai == 'QUA_HAN') return 'QUA_HAN';

    final due = hanNop;
    if (trangThai == 'CHUA_THANH_TOAN' && due != null) {
      final todayDate = DateTime(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
      );
      final dueDate = DateTime(due.year, due.month, due.day);
      if (dueDate.isBefore(todayDate)) {
        return 'QUA_HAN';
      }
    }
    return trangThai;
  }

  String get effectiveStatus => effectiveStatusAt(DateTime.now());

  int overdueDaysAt(DateTime referenceDate) {
    if (effectiveStatusAt(referenceDate) != 'QUA_HAN') return 0;
    if (serverOverdueDays != null && serverOverdueDays! > 0) {
      return serverOverdueDays!;
    }
    final due = hanNop;
    if (due == null) return 0;
    final todayDate = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final dueDate = DateTime(due.year, due.month, due.day);
    final diff = todayDate.difference(dueDate).inDays;
    return diff > 0 ? diff : 0;
  }

  int get overdueDays => overdueDaysAt(DateTime.now());

  int? daysUntilDueAt(DateTime referenceDate) {
    if (effectiveStatusAt(referenceDate) != 'CHUA_THANH_TOAN') return null;
    final due = hanNop;
    if (due == null) return null;
    final todayDate = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final dueDate = DateTime(due.year, due.month, due.day);
    return dueDate.difference(todayDate).inDays;
  }

  int? get daysUntilDue => daysUntilDueAt(DateTime.now());

  bool isDueSoonAt(DateTime referenceDate, {int withinDays = 5}) {
    final days = daysUntilDueAt(referenceDate);
    return days != null && days >= 0 && days <= withinDays;
  }

  bool get isDueSoon => isDueSoonAt(DateTime.now());

  bool get canSubmitPayment =>
      effectiveStatus == 'CHUA_THANH_TOAN' || effectiveStatus == 'QUA_HAN';

  bool get isPaid => effectiveStatus == 'DA_THANH_TOAN';

  bool get isPendingApproval =>
      effectiveStatus == 'CHO_DUYET' || effectiveStatus == 'CHO_XAC_NHAN';

  bool get isOverdue => effectiveStatus == 'QUA_HAN';

  bool get hasPenalty => tienPhat > 0;

  bool get isAutoIssued => nguonPhatHanh == 'TU_DONG';

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final rawLines = json['chiTiet'];
    final lines = <InvoiceLineItemModel>[];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is Map<String, dynamic>) {
          lines.add(InvoiceLineItemModel.fromJson(item));
        }
      }
    }

    final rawTienGoc = json['tienGoc'];
    return InvoiceModel(
      id: parseInt(json['id']),
      canHoId: parseInt(json['canHoId']),
      maCanHo: (json['maCanHo'] ?? '').toString(),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: (json['tenToaNha'] ?? '').toString(),
      thang: (json['thang'] ?? '').toString(),
      tongTien: parseDouble(json['tongTien']),
      hanNop: parseDateTime(json['hanNop']),
      trangThai: (json['trangThai'] ?? '').toString(),
      hopDongId: parseNullableInt(json['hopDongId']),
      nguonPhatHanh: (json['nguonPhatHanh'] ?? 'THU_CONG').toString(),
      tienGoc: rawTienGoc != null ? parseDouble(rawTienGoc) : null,
      tienPhat: parseDouble(json['tienPhat'] ?? json['soTienPhat']),
      serverOverdueDays: parseNullableInt(json['soNgayQuaHan']),
      capCanhBao: parseInt(json['capCanhBao']),
      maCanhBao: json['maCanhBao']?.toString(),
      chiTiet: lines,
    );
  }
}

class ReceiptModel {
  final int id;
  final int thanhToanId;
  final int hoaDonId;
  final String soBienLai;
  final double soTien;
  final DateTime? phatHanhLuc;
  final bool thanhToanGiaLap;

  const ReceiptModel({
    required this.id,
    required this.thanhToanId,
    required this.hoaDonId,
    required this.soBienLai,
    required this.soTien,
    this.phatHanhLuc,
    this.thanhToanGiaLap = false,
  });

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    return ReceiptModel(
      id: parseInt(json['id']),
      thanhToanId: parseInt(json['thanhToanId']),
      hoaDonId: parseInt(json['hoaDonId']),
      soBienLai: (json['soBienLai'] ?? '').toString(),
      soTien: parseDouble(json['soTien']),
      phatHanhLuc: parseDateTime(json['phatHanhLuc']),
      thanhToanGiaLap: json['thanhToanGiaLap'] == true,
    );
  }
}
