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

  // Extended Phase 7 apartment fields
  final int? tang;
  final int? soPhongNgu;
  final int? soPhongTam;
  final String? huong;
  final String? trangThaiCanHo;
  final String? maDongHoDien;
  final String? maDongHoNuoc;
  final String? ghiChuBanGiao;

  const ApartmentModel({
    required this.id,
    required this.toaNhaId,
    required this.tenToaNha,
    this.diaChiToaNha,
    required this.maCanHo,
    required this.dienTich,
    this.cuDan = const [],
    this.tang,
    this.soPhongNgu,
    this.soPhongTam,
    this.huong,
    this.trangThaiCanHo,
    this.maDongHoDien,
    this.maDongHoNuoc,
    this.ghiChuBanGiao,
  });

  String get displayLabel => '$maCanHo • $tenToaNha';

  String get trangThaiCanHoLabel => switch (trangThaiCanHo) {
        'DANG_SU_DUNG' => 'Đang sử dụng',
        'TRONG' => 'Đang trống',
        'BAO_TRI' => 'Đang bảo trì',
        _ => trangThaiCanHo ?? '',
      };

  bool get hasExtendedInfo =>
      tang != null ||
      soPhongNgu != null ||
      soPhongTam != null ||
      (huong?.isNotEmpty ?? false) ||
      (trangThaiCanHo?.isNotEmpty ?? false) ||
      (maDongHoDien?.isNotEmpty ?? false) ||
      (maDongHoNuoc?.isNotEmpty ?? false) ||
      (ghiChuBanGiao?.isNotEmpty ?? false);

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
      tang: parseNullableInt(json['tang']),
      soPhongNgu: parseNullableInt(json['soPhongNgu']),
      soPhongTam: parseNullableInt(json['soPhongTam']),
      huong: json['huong']?.toString(),
      trangThaiCanHo:
          (json['trangThaiCanHo'] ?? json['trangThai'])?.toString(),
      maDongHoDien:
          (json['maDongHoDien'] ?? json['maCongToDien'])?.toString(),
      maDongHoNuoc:
          (json['maDongHoNuoc'] ?? json['maCongToNuoc'])?.toString(),
      ghiChuBanGiao: json['ghiChuBanGiao']?.toString(),
    );
  }
}

class FeeItemModel {
  final int id;
  final int toaNhaId;
  final String tenToaNha;
  final String ten;
  final String cachTinh;
  final String chuKy;
  final double donGia;

  const FeeItemModel({
    required this.id,
    required this.toaNhaId,
    required this.tenToaNha,
    required this.ten,
    required this.cachTinh,
    this.chuKy = 'THANG',
    required this.donGia,
  });

  bool get isWeekly => chuKy == 'TUAN';

  String get cachTinhLabel => switch (cachTinh) {
        'THEO_M2' =>
          isWeekly ? 'Theo diện tích (m²/tuần)' : 'Theo diện tích (m²)',
        'CO_DINH' => isWeekly ? 'Cố định hàng tuần' : 'Cố định hàng tháng',
        'THEO_SO_LUONG' =>
          isWeekly ? 'Theo số lượng (tuần)' : 'Theo số lượng',
        _ => cachTinh,
      };

  String get unitSuffix => switch (cachTinh) {
        'THEO_M2' => isWeekly ? '/m²/tuần' : '/m²',
        'CO_DINH' => isWeekly ? '/tuần' : '/tháng',
        'THEO_SO_LUONG' => isWeekly ? '/đơn vị/tuần' : '/đơn vị',
        _ => isWeekly ? '/tuần' : '',
      };

  factory FeeItemModel.fromJson(Map<String, dynamic> json) {
    final rawCycle = json['chuKy']?.toString().trim();
    return FeeItemModel(
      id: parseInt(json['id']),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: (json['tenToaNha'] ?? '').toString(),
      ten: (json['ten'] ?? '').toString(),
      cachTinh: (json['cachTinh'] ?? '').toString(),
      chuKy: (rawCycle != null && rawCycle.isNotEmpty) ? rawCycle : 'THANG',
      donGia: parseDouble(json['donGia']),
    );
  }
}
