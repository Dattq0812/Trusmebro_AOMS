import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';

class ServiceApi {
  final ApiClient _client;

  const ServiceApi(this._client);

  List<dynamic> _requireList(Map<String, dynamic> json, String label) {
    final data = json['duLieu'];
    if (data is! List) {
      throw ApiException('Dữ liệu $label từ máy chủ không đúng định dạng.');
    }
    return data;
  }

  Future<List<FacilityModel>> getFacilities() async {
    final json = await _client.getJson('/api/tien-ich');
    final data = _requireList(json, 'danh sách tiện ích');
    return data
        .whereType<Map<String, dynamic>>()
        .map(FacilityModel.fromJson)
        .toList();
  }

  /// Fetches resident facility booking history (`GET /api/dat-tien-ich`).
  /// Returns `null` if the endpoint is unavailable (404) on older backends.
  Future<List<FacilityBookingModel>?> tryGetMyFacilityBookings() async {
    try {
      final json = await _client.getJson('/api/dat-tien-ich');
      final data = _requireList(json, 'lịch sử đặt tiện ích');
      return data
          .whereType<Map<String, dynamic>>()
          .map(FacilityBookingModel.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<FacilityBookingModel> bookFacility({
    required int facilityId,
    required int khungGioId,
    required int soLuong,
    int? canHoId,
    String? facilityName,
    String? slotSummary,
    DateTime? batDau,
    DateTime? ketThuc,
  }) async {
    final body = <String, dynamic>{
      'khungGioId': khungGioId,
      'soLuong': soLuong,
    };
    if (canHoId != null && canHoId > 0) {
      body['canHoId'] = canHoId;
    }

    final json = await _client.postJson(
      '/api/tien-ich/$facilityId/dat-cho',
      data: body,
    );
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin lượt đặt tiện ích.');
    }
    return FacilityBookingModel.fromJson(
      data,
      facilityName: facilityName,
      slotSummary: slotSummary,
      batDau: batDau,
      ketThuc: ketThuc,
    );
  }

  Future<void> cancelFacilityBooking(int bookingId) async {
    await _client.deleteNoContent('/api/dat-tien-ich/$bookingId');
  }

  // Phase 7: Service Catalog & Slot Bookings
  Future<List<CatalogServiceModel>> getCatalogServices() async {
    final json = await _client.getJson('/api/dich-vu');
    final data = _requireList(json, 'danh mục dịch vụ');
    return data
        .whereType<Map<String, dynamic>>()
        .map(CatalogServiceModel.fromJson)
        .toList();
  }

  Future<List<ServiceSlotModel>> getServiceSlots(int serviceId) async {
    final json = await _client.getJson('/api/dich-vu/$serviceId/khung-gio');
    final data = _requireList(json, 'khung giờ dịch vụ');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceSlotModel.fromJson)
        .toList();
  }

  Future<ServiceBookingModel> bookCatalogService({
    required int serviceId,
    required int khungGioId,
    int? canHoId,
    required int soLuong,
  }) async {
    final body = <String, dynamic>{
      'khungGioId': khungGioId,
      'soLuong': soLuong,
    };
    if (canHoId != null && canHoId > 0) {
      body['canHoId'] = canHoId;
    }

    final json = await _client.postJson(
      '/api/dich-vu/$serviceId/dat-cho',
      data: body,
    );
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin lượt đặt dịch vụ.');
    }
    return ServiceBookingModel.fromJson(data);
  }

  Future<List<ServiceBookingModel>> getMyServiceBookings({
    String? trangThai,
  }) async {
    final json = await _client.getJson(
      '/api/dat-dich-vu',
      queryParameters: trangThai != null && trangThai.isNotEmpty
          ? {'trangThai': trangThai}
          : null,
    );
    final data = _requireList(json, 'lịch sử đặt dịch vụ');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceBookingModel.fromJson)
        .toList();
  }

  Future<void> cancelServiceBooking(int bookingId) async {
    await _client.deleteNoContent('/api/dat-dich-vu/$bookingId');
  }

  Future<List<ElevatorRegistrationModel>> getElevatorRegistrations() async {
    final json = await _client.getJson('/api/thang-may/dang-ky');
    final data = _requireList(json, 'danh sách đăng ký thang máy');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ElevatorRegistrationModel.fromJson)
        .toList();
  }

  Future<ElevatorRegistrationModel> createElevatorRegistration({
    required int canHoId,
    required String ngayChuyen,
    required String gioBatDau,
    required String gioKetThuc,
    String? ghiChu,
  }) async {
    final body = <String, dynamic>{
      'canHoId': canHoId,
      'ngayChuyen': ngayChuyen,
      'gioBatDau': gioBatDau,
      'gioKetThuc': gioKetThuc,
    };
    if (ghiChu != null && ghiChu.trim().isNotEmpty) {
      body['ghiChu'] = ghiChu.trim();
    }

    final json = await _client.postJson('/api/thang-may/dang-ky', data: body);
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin đăng ký thang máy.');
    }
    return ElevatorRegistrationModel.fromJson(data);
  }

  Future<List<ServiceRegistrationModel>> getServiceRegistrations() async {
    final json = await _client.getJson('/api/dang-ky-dich-vu');
    final data = _requireList(json, 'danh sách đăng ký dịch vụ');
    return data
        .whereType<Map<String, dynamic>>()
        .map(ServiceRegistrationModel.fromJson)
        .toList();
  }

  Future<ServiceRegistrationModel> createServiceRegistration({
    required int canHoId,
    required String tenDichVu,
    String? moTa,
  }) async {
    final body = <String, dynamic>{
      'canHoId': canHoId,
      'tenDichVu': tenDichVu.trim(),
    };
    if (moTa != null && moTa.trim().isNotEmpty) {
      body['moTa'] = moTa.trim();
    }

    final json = await _client.postJson('/api/dang-ky-dich-vu', data: body);
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin đăng ký dịch vụ.');
    }
    return ServiceRegistrationModel.fromJson(data);
  }
}
