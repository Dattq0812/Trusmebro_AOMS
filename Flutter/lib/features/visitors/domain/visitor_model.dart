import 'package:flutter_apt/core/utils/formatters.dart';

class VisitorModel {
  final int id;
  final int nguoiDungId;
  final int canHoId;
  final String? maCanHo;
  final String tenKhach;
  final String? giayTo;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final String? ghiChu;
  final DateTime? taoLuc;

  const VisitorModel({
    required this.id,
    required this.nguoiDungId,
    required this.canHoId,
    this.maCanHo,
    required this.tenKhach,
    this.giayTo,
    this.batDau,
    this.ketThuc,
    this.ghiChu,
    this.taoLuc,
  });

  factory VisitorModel.fromJson(Map<String, dynamic> json) {
    return VisitorModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      canHoId: parseInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
      tenKhach: (json['tenKhach'] ?? '').toString(),
      giayTo: json['giayTo']?.toString(),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
      ghiChu: json['ghiChu']?.toString(),
      taoLuc: parseDateTime(json['taoLuc']),
    );
  }
}
