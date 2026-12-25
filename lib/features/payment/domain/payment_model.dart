import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';

class SimulatedTransferInfo {
  final String nganHang;
  final String soTaiKhoan;
  final String chuTaiKhoan;
  final String noiDung;
  final bool laDuLieuMau;

  const SimulatedTransferInfo({
    required this.nganHang,
    required this.soTaiKhoan,
    required this.chuTaiKhoan,
    required this.noiDung,
    this.laDuLieuMau = true,
  });

  factory SimulatedTransferInfo.fromJson(Map<String, dynamic> json) {
    return SimulatedTransferInfo(
      nganHang: (json['nganHang'] ?? '').toString(),
      soTaiKhoan: (json['soTaiKhoan'] ?? '').toString(),
      chuTaiKhoan: (json['chuTaiKhoan'] ?? '').toString(),
      noiDung: (json['noiDung'] ?? '').toString(),
      laDuLieuMau: json['laDuLieuMau'] == true,
    );
  }
}

class PaymentModel {
  final int id;
  final int hoaDonId;
  final int nguoiDungId;
  final String maGiaoDich;
  final double soTien;
  final String phuongThuc;
  final String trangThai;
  final String? ghiChu;
  final DateTime? taoLuc;
  final DateTime? capNhatLuc;
  final int? duyetBoi;
  final DateTime? duyetLuc;
  final ReceiptModel? bienLai;
  final bool thanhToanGiaLap;
  final SimulatedTransferInfo? thongTinChuyenKhoan;

  const PaymentModel({
    required this.id,
    required this.hoaDonId,
    required this.nguoiDungId,
    required this.maGiaoDich,
    required this.soTien,
    required this.phuongThuc,
    required this.trangThai,
    this.ghiChu,
    this.taoLuc,
    this.capNhatLuc,
    this.duyetBoi,
    this.duyetLuc,
    this.bienLai,
    this.thanhToanGiaLap = false,
    this.thongTinChuyenKhoan,
  });

  bool get isApproved => trangThai == 'DA_DUYET';

  bool get isPending =>
      trangThai == 'CHO_DUYET' || trangThai == 'CHO_XAC_NHAN';

  String get phuongThucLabel => switch (phuongThuc) {
        'CHUYEN_KHOAN' => 'Chuyển khoản ngân hàng',
        'TIEN_MAT' => 'Tiền mặt tại quầy',
        _ => phuongThuc,
      };

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final rawReceipt = json['bienLai'];
    final rawTransfer = json['thongTinChuyenKhoan'];

    return PaymentModel(
      id: parseInt(json['id']),
      hoaDonId: parseInt(json['hoaDonId']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      maGiaoDich: (json['maGiaoDich'] ?? '').toString(),
      soTien: parseDouble(json['soTien']),
      phuongThuc: (json['phuongThuc'] ?? '').toString(),
      trangThai: (json['trangThai'] ?? '').toString(),
      ghiChu: json['ghiChu']?.toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      capNhatLuc: parseDateTime(json['capNhatLuc']),
      duyetBoi: parseNullableInt(json['duyetBoi']),
      duyetLuc: parseDateTime(json['duyetLuc']),
      bienLai: rawReceipt is Map<String, dynamic>
          ? ReceiptModel.fromJson(rawReceipt)
          : null,
      thanhToanGiaLap: json['thanhToanGiaLap'] == true,
      thongTinChuyenKhoan: rawTransfer is Map<String, dynamic>
          ? SimulatedTransferInfo.fromJson(rawTransfer)
          : null,
    );
  }
}
