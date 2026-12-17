import 'package:flutter_apt/core/utils/formatters.dart';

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
  });

  String get phuongThucLabel => switch (phuongThuc) {
        'CHUYEN_KHOAN' => 'Chuyển khoản ngân hàng',
        'VI_DIEN_TU' => 'Ví điện tử',
        'TIEN_MAT' => 'Tiền mặt tại quầy',
        _ => phuongThuc,
      };

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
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
    );
  }
}
