import 'package:flutter_apt/core/utils/formatters.dart';

class ApartmentResidentModel {
  final int id;
  final String email;
  final String hoTen;
  final String? sdt;
  final String vaiTro;
  final String vaiTroCuDan;
  final DateTime? batDau;
  final DateTime? ketThuc;

  const ApartmentResidentModel({
    required this.id,
    required this.email,
    required this.hoTen,
    this.sdt,
    required this.vaiTro,
    required this.vaiTroCuDan,
    this.batDau,
    this.ketThuc,
  });

  factory ApartmentResidentModel.fromJson(Map<String, dynamic> json) {
    return ApartmentResidentModel(
      id: parseInt(json['id']),
      email: (json['email'] ?? '').toString(),
      hoTen: (json['hoTen'] ?? '').toString(),
      sdt: json['sdt']?.toString(),
      vaiTro: (json['vaiTro'] ?? '').toString(),
      vaiTroCuDan: (json['vaiTroCuDan'] ?? '').toString(),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
    );
  }
}

class ApartmentModel {
  final int id;
  final int toaNhaId;
  final String tenToaNha;
  final String? diaChiToaNha;
  final String maCanHo;
  final double dienTich;
  final List<ApartmentResidentModel> cuDan;

  const ApartmentModel({
    required this.id,
    required this.toaNhaId,
    required this.tenToaNha,
    this.diaChiToaNha,
    required this.maCanHo,
    required this.dienTich,
    this.cuDan = const [],
  });

  String get displayLabel => '$maCanHo • $tenToaNha';

  factory ApartmentModel.fromJson(Map<String, dynamic> json) {
    final rawResidents = json['cuDan'];
    final residents = <ApartmentResidentModel>[];
    if (rawResidents is List) {
      for (final item in rawResidents) {
        if (item is Map<String, dynamic>) {
          residents.add(ApartmentResidentModel.fromJson(item));
        }
      }
    }

    return ApartmentModel(
      id: parseInt(json['id']),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: (json['tenToaNha'] ?? '').toString(),
      diaChiToaNha: json['diaChiToaNha']?.toString(),
      maCanHo: (json['maCanHo'] ?? '').toString(),
      dienTich: parseDouble(json['dienTich']),
      cuDan: residents,
    );
  }
}

class FeeItemModel {
  final int id;
  final int toaNhaId;
  final String tenToaNha;
  final String ten;
  final String cachTinh;
  final double donGia;

  const FeeItemModel({
    required this.id,
    required this.toaNhaId,
    required this.tenToaNha,
    required this.ten,
    required this.cachTinh,
    required this.donGia,
  });

  String get cachTinhLabel => switch (cachTinh) {
        'THEO_M2' => 'Theo diện tích (m²)',
        'CO_DINH' => 'Cố định hàng tháng',
        'THEO_SO_LUONG' => 'Theo số lượng',
        _ => cachTinh,
      };

  String get unitSuffix => switch (cachTinh) {
        'THEO_M2' => '/m²',
        'CO_DINH' => '/tháng',
        'THEO_SO_LUONG' => '/đơn vị',
        _ => '',
      };

  factory FeeItemModel.fromJson(Map<String, dynamic> json) {
    return FeeItemModel(
      id: parseInt(json['id']),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: (json['tenToaNha'] ?? '').toString(),
      ten: (json['ten'] ?? '').toString(),
      cachTinh: (json['cachTinh'] ?? '').toString(),
      donGia: parseDouble(json['donGia']),
    );
  }
}
