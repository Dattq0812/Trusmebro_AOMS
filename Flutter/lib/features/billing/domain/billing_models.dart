import 'package:flutter_apt/core/utils/formatters.dart';

class InvoiceLineItemModel {
  final int id;
  final int khoanPhiId;
  final String tenKhoan;
  final double soLuong;
  final double donGia;
  final double thanhTien;

  const InvoiceLineItemModel({
    required this.id,
    required this.khoanPhiId,
    required this.tenKhoan,
    required this.soLuong,
    required this.donGia,
    required this.thanhTien,
  });

  factory InvoiceLineItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItemModel(
      id: parseInt(json['id']),
      khoanPhiId: parseInt(json['khoanPhiId']),
      tenKhoan: (json['tenKhoan'] ?? '').toString(),
      soLuong: parseDouble(json['soLuong']),
      donGia: parseDouble(json['donGia']),
      thanhTien: parseDouble(json['thanhTien']),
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
    this.chiTiet = const [],
  });

  bool get canSubmitPayment =>
      trangThai == 'CHUA_THANH_TOAN' || trangThai == 'QUA_HAN';

  bool get isPaid => trangThai == 'DA_THANH_TOAN';

  bool get isPendingApproval => trangThai == 'CHO_DUYET';

  bool get isOverdue => trangThai == 'QUA_HAN';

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

  const ReceiptModel({
    required this.id,
    required this.thanhToanId,
    required this.hoaDonId,
    required this.soBienLai,
    required this.soTien,
    this.phatHanhLuc,
  });

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    return ReceiptModel(
      id: parseInt(json['id']),
      thanhToanId: parseInt(json['thanhToanId']),
      hoaDonId: parseInt(json['hoaDonId']),
      soBienLai: (json['soBienLai'] ?? '').toString(),
      soTien: parseDouble(json['soTien']),
      phatHanhLuc: parseDateTime(json['phatHanhLuc']),
    );
  }
}
