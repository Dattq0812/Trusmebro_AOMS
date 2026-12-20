import 'package:flutter_apt/core/utils/formatters.dart';

class NotificationModel {
  final int id;
  final String tieuDe;
  final String noiDung;
  final String phamVi;
  final int? toaNhaId;
  final int? canHoId;
  final DateTime? taoLuc;
  final DateTime? daDocLuc;

  const NotificationModel({
    required this.id,
    required this.tieuDe,
    required this.noiDung,
    required this.phamVi,
    this.toaNhaId,
    this.canHoId,
    this.taoLuc,
    this.daDocLuc,
  });

  bool get isRead => daDocLuc != null;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: parseInt(json['id']),
      tieuDe: (json['tieuDe'] ?? '').toString(),
      noiDung: (json['noiDung'] ?? '').toString(),
      phamVi: (json['phamVi'] ?? '').toString(),
      toaNhaId: parseNullableInt(json['toaNhaId']),
      canHoId: parseNullableInt(json['canHoId']),
      taoLuc: parseDateTime(json['taoLuc']),
      daDocLuc: parseDateTime(json['daDocLuc']),
    );
  }
}
