import 'package:flutter_apt/core/utils/formatters.dart';

class FacilitySlotModel {
  final int id;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final int sucChua;
  final int? gioiHanMoiNguoi;
  final int daDat;
  final int conTrong;

  const FacilitySlotModel({
    required this.id,
    this.batDau,
    this.ketThuc,
    required this.sucChua,
    this.gioiHanMoiNguoi,
    required this.daDat,
    required this.conTrong,
  });

  bool get isAvailable => conTrong > 0;

  int get maxBookableQuantity => remainingPersonalQuota(0);

  /// Remaining bookable quantity for a resident who has already booked
  /// [alreadyBookedByUser] active (`DA_DAT`) seats in this slot.
  int remainingPersonalQuota(int alreadyBookedByUser) {
    if (conTrong <= 0) return 0;
    final limit = gioiHanMoiNguoi;
    if (limit == null || limit <= 0) return conTrong;
    final personalRemaining = limit - alreadyBookedByUser;
    if (personalRemaining <= 0) return 0;
    return conTrong < personalRemaining ? conTrong : personalRemaining;
  }

  factory FacilitySlotModel.fromJson(Map<String, dynamic> json) {
    final capacity = parseInt(json['sucChua']);
    final booked = parseInt(json['daDat']);
    return FacilitySlotModel(
      id: parseInt(json['id']),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
      sucChua: capacity,
      gioiHanMoiNguoi: parseNullableInt(json['gioiHanMoiNguoi']),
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
  final int? canHoId;
  final String? maCanHo;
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
    this.canHoId,
    this.maCanHo,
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
      canHoId: canHoId,
      maCanHo: maCanHo,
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
      'canHoId': canHoId,
      'maCanHo': maCanHo,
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
      canHoId: parseNullableInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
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

class CatalogServiceModel {
  final int id;
  final int toaNhaId;
  final String? tenToaNha;
  final String maDichVu;
  final String ten;
  final String? nhom;
  final String? moTa;
  final double donGia;
  final int thoiLuongPhut;
  final bool dangHoatDong;

  const CatalogServiceModel({
    required this.id,
    required this.toaNhaId,
    this.tenToaNha,
    required this.maDichVu,
    required this.ten,
    this.nhom,
    this.moTa,
    required this.donGia,
    required this.thoiLuongPhut,
    required this.dangHoatDong,
  });

  bool get isFree => donGia <= 0;

  factory CatalogServiceModel.fromJson(Map<String, dynamic> json) {
    return CatalogServiceModel(
      id: parseInt(json['id']),
      toaNhaId: parseInt(json['toaNhaId']),
      tenToaNha: json['tenToaNha']?.toString(),
      maDichVu: (json['maDichVu'] ?? '').toString(),
      ten: (json['ten'] ?? '').toString(),
      nhom: json['nhom']?.toString(),
      moTa: json['moTa']?.toString(),
      donGia: parseDouble(json['donGia']),
      thoiLuongPhut: parseInt(json['thoiLuongPhut'], fallback: 60),
      dangHoatDong: json['dangHoatDong'] != false,
    );
  }
}

class ServiceSlotModel {
  final int id;
  final int dichVuId;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final int sucChua;
  final int? gioiHanMoiNguoi;
  final int daDat;
  final int conTrong;

  const ServiceSlotModel({
    required this.id,
    required this.dichVuId,
    this.batDau,
    this.ketThuc,
    required this.sucChua,
    this.gioiHanMoiNguoi,
    required this.daDat,
    required this.conTrong,
  });

  bool get isAvailable => conTrong > 0;

  int get maxBookableQuantity => remainingPersonalQuota(0);

  /// Remaining bookable quantity for a resident who has already booked
  /// [alreadyBookedByUser] active (`DA_DAT`) seats in this slot.
  int remainingPersonalQuota(int alreadyBookedByUser) {
    if (conTrong <= 0) return 0;
    final limit = gioiHanMoiNguoi;
    if (limit == null || limit <= 0) return conTrong;
    final personalRemaining = limit - alreadyBookedByUser;
    if (personalRemaining <= 0) return 0;
    return conTrong < personalRemaining ? conTrong : personalRemaining;
  }

  factory ServiceSlotModel.fromJson(Map<String, dynamic> json) {
    final capacity = parseInt(json['sucChua']);
    final booked = parseInt(json['daDat']);
    return ServiceSlotModel(
      id: parseInt(json['id']),
      dichVuId: parseInt(json['dichVuId']),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
      sucChua: capacity,
      gioiHanMoiNguoi: parseNullableInt(json['gioiHanMoiNguoi']),
      daDat: booked,
      conTrong: parseInt(json['conTrong'], fallback: capacity - booked),
    );
  }
}

class ServiceBookingModel {
  final int id;
  final int nguoiDungId;
  final int canHoId;
  final String? maCanHo;
  final int khungGioId;
  final int? dichVuId;
  final String? maDichVu;
  final String? tenDichVu;
  final DateTime? batDau;
  final DateTime? ketThuc;
  final int soLuong;
  final double donGia;
  final double thanhTien;
  final String trangThai;
  final DateTime? taoLuc;
  final DateTime? huyLuc;

  const ServiceBookingModel({
    required this.id,
    required this.nguoiDungId,
    required this.canHoId,
    this.maCanHo,
    required this.khungGioId,
    this.dichVuId,
    this.maDichVu,
    this.tenDichVu,
    this.batDau,
    this.ketThuc,
    required this.soLuong,
    required this.donGia,
    required this.thanhTien,
    required this.trangThai,
    this.taoLuc,
    this.huyLuc,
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

  factory ServiceBookingModel.fromJson(Map<String, dynamic> json) {
    final qty = parseInt(json['soLuong'], fallback: 1);
    final unit = parseDouble(json['donGia']);
    return ServiceBookingModel(
      id: parseInt(json['id']),
      nguoiDungId: parseInt(json['nguoiDungId']),
      canHoId: parseInt(json['canHoId']),
      maCanHo: json['maCanHo']?.toString(),
      khungGioId: parseInt(json['khungGioId']),
      dichVuId: parseNullableInt(json['dichVuId']),
      maDichVu: json['maDichVu']?.toString(),
      tenDichVu: json['tenDichVu']?.toString(),
      batDau: parseDateTime(json['batDau']),
      ketThuc: parseDateTime(json['ketThuc']),
      soLuong: qty,
      donGia: unit,
      thanhTien: parseDouble(json['thanhTien'], fallback: qty * unit),
      trangThai: (json['trangThai'] ?? 'DA_DAT').toString(),
      taoLuc: parseDateTime(json['taoLuc']),
      huyLuc: parseDateTime(json['huyLuc']),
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
