import 'package:flutter_apt/core/utils/formatters.dart';

class FacilitySlotModel {
  final int id;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final int sucChua;
  final int daDat;
  final int conTrong;

  const FacilitySlotModel({
    required this.id,
    this.batDau,
    this.ketThuc,
    required this.sucChua,
    required this.daDat,
    required this.conTrong,
  });

  bool get isAvailable => conTrong > 0;

  factory FacilitySlotModel.fromJson(Map<String, dynamic> json) {
    final capacity = parseInt(json['sucChua']);
    final booked = parseInt(json['daDat']);
    return FacilitySlotModel(
      id: parseInt(json['id']),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
      sucChua: capacity,
      daDat: booked,
      conTrong: parseInt(json['conTrong'], fallback: capacity - booked),
    );
  }
}

class FacilityModel {
  final int id;
  final int toaNhaId;
  final String ten;
  final String? moTa;
  final int sucChua;
  final bool dangHoatDong;
  final List<FacilitySlotModel> khungGio;

  const FacilityModel({
    required this.id,
    required this.toaNhaId,
    required this.ten,
    this.moTa,
    required this.sucChua,
    required this.dangHoatDong,
    this.khungGio = const [],
  });

  factory FacilityModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['khungGio'];
    final slots = <FacilitySlotModel>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map<String, dynamic>) {
          slots.add(FacilitySlotModel.fromJson(item));
        }
      }
    }

    return FacilityModel(
      id: parseInt(json['id']),
      toaNhaId: parseInt(json['toaNhaId']),
      ten: (json['ten'] ?? '').toString(),
      moTa: json['moTa']?.toString(),
      sucChua: parseInt(json['sucChua']),
      dangHoatDong: json['dangHoatDong'] == true,
      khungGio: slots,
    );
  }
}

class FacilityBookingModel {
  final int id;
  final int khungGioId;
  final int nguoiDungId;
  final int soLuong;
  final String trangThai;
  final DateTime? taoLuc;
  final DateTime? huyLuc;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final String? facilityName;
  final String? slotSummary;

  const FacilityBookingModel({
    required this.id,
    required this.khungGioId,
    required this.nguoiDungId,
    required this.soLuong,
    required this.trangThai,
    this.taoLuc,
    this.huyLuc,
    this.batDau,
    this.ketThuc,
    this.facilityName,
    this.slotSummary,
  });

  bool canCancelAt(DateTime now) {
    if (trangThai != 'DA_DAT') return false;
    if (batDau == null) return true;
    return batDau!.isAfter(now);
  }

  bool get canCancel => canCancelAt(DateTime.now());

  bool isUpcomingAt(DateTime now) {
    if (trangThai != 'DA_DAT') return false;
    if (ketThuc != null) return ketThuc!.isAfter(now);
    if (batDau != null) return batDau!.isAfter(now);
    return true;
  }

  bool get isUpcoming => isUpcomingAt(DateTime.now());

  bool get isCancelled => trangThai == 'DA_HUY';

  FacilityBookingModel copyWith({
    String? trangThai,
    DateTime? huyLuc,
  }) {
    return FacilityBookingModel(
      id: id,
      khungGioId: khungGioId,
      nguoiDungId: nguoiDungId,
      soLuong: soLuong,
      trangThai: trangThai ?? this.trangThai,
      taoLuc: taoLuc,
      huyLuc: huyLuc ?? this.huyLuc,
      batDau: batDau,
      ketThuc: ketThuc,
      facilityName: facilityName,
      slotSummary: slotSummary,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'khungGioId': khungGioId,
      'nguoiDungId': nguoiDungId,
      'soLuong': soLuong,
      'trangThai': trangThai,
      'taoLuc': taoLuc?.toIso8601String(),
      'huyLuc': huyLuc?.toIso8601String(),
      'batDau': batDau?.toIso8601String(),
      'ketThuc': ketThuc?.toIso8601String(),
      'facilityName': facilityName,
      'slotSummary': slotSummary,
    };
  }

  factory FacilityBookingModel.fromJson(
    Map<String, dynamic> json, {
    String? facilityName,
    String? slotSummary,
    DateTime? batDau,
    DateTime? ketThuc,
  }) {
    final parsedStart = batDau ?? parseDateTime(json['batDau']);
    final parsedEnd = ketThuc ?? parseDateTime(json['ketThuc']);
    final resolvedSummary = slotSummary ??
        json['slotSummary']?.toString() ??
        (parsedStart != null && parsedEnd != null
            ? formatTimeRange(parsedStart, parsedEnd)
            : null);

    return FacilityBookingModel(
      id: parseInt(json['id']),
      khungGioId: parseInt(json['khungGioId']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      soLuong: parseInt(json['soLuong'], fallback: 1),
      trangThai: (json['trangThai'] ?? 'DA_DAT').toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      huyLuc: parseDateTime(json['huyLuc']),
      batDau: parsedStart,
      ketThuc: parsedEnd,
      facilityName: facilityName ??
          json['facilityName']?.toString() ??
          json['tenTienIch']?.toString(),
      slotSummary: resolvedSummary,
    );
  }
}

class ElevatorRegistrationModel {
  final int id;
  final int nguoiDungId;
  final int canHoId;
  final String? maCanHo;
  final DateTime? ngayChuyen;
  final String gioBatDau;
  final String gioKetThuc;
  final String? ghiChu;
  final String trangThai;
  final DateTime? taoLuc;
  final int? duyetBoi;
  final DateTime? duyetLuc;

  const ElevatorRegistrationModel({
    required this.id,
    required this.nguoiDungId,
    required this.canHoId,
    this.maCanHo,
    this.ngayChuyen,
    required this.gioBatDau,
    required this.gioKetThuc,
    this.ghiChu,
    required this.trangThai,
    this.taoLuc,
    this.duyetBoi,
    this.duyetLuc,
  });

  factory ElevatorRegistrationModel.fromJson(Map<String, dynamic> json) {
    return ElevatorRegistrationModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      canHoId: parseInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
      ngayChuyen: parseDateTime(json['ngayChuyen']),
      gioBatDau: (json['gioBatDau'] ?? '').toString(),
      gioKetThuc: (json['gioKetThuc'] ?? '').toString(),
      ghiChu: json['ghiChu']?.toString(),
      trangThai: (json['trangThai'] ?? '').toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      duyetBoi: parseNullableInt(json['duyetBoi']),
      duyetLuc: parseDateTime(json['duyetLuc']),
    );
  }
}

class ServiceRegistrationModel {
  final int id;
  final int nguoiDungId;
  final int canHoId;
  final String? maCanHo;
  final String tenDichVu;
  final String? moTa;
  final String trangThai;
  final DateTime? taoLuc;
  final int? duyetBoi;
  final DateTime? duyetLuc;

  const ServiceRegistrationModel({
    required this.id,
    required this.nguoiDungId,
    required this.canHoId,
    this.maCanHo,
    required this.tenDichVu,
    this.moTa,
    required this.trangThai,
    this.taoLuc,
    this.duyetBoi,
    this.duyetLuc,
  });

  factory ServiceRegistrationModel.fromJson(Map<String, dynamic> json) {
    return ServiceRegistrationModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      canHoId: parseInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
      tenDichVu: (json['tenDichVu'] ?? '').toString(),
      moTa: json['moTa']?.toString(),
      trangThai: (json['trangThai'] ?? '').toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      duyetBoi: parseNullableInt(json['duyetBoi']),
      duyetLuc: parseDateTime(json['duyetLuc']),
    );
  }
}
