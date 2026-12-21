import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/services/domain/service_models.dart';

class ServiceApi {
  final ApiClient _client;

  const ServiceApi(this._client);

  Future<List<FacilityModel>> getFacilities() async {
    final json = await _client.getJson('/api/tien-ich');
    final data = json['duLieu'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(FacilityModel.fromJson)
        .toList();
  }

  /// Attempts to fetch resident booking history if the backend supports
  /// `GET /api/dat-tien-ich`. Returns `null` cleanly if the endpoint is not
  /// yet deployed on the backend (404), allowing local persisted fallback.
  Future<List<FacilityBookingModel>?> tryGetMyFacilityBookings() async {
    try {
      final json = await _client.getJson('/api/dat-tien-ich');
      final data = json['duLieu'];
      if (data is! List) return [];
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
    String? facilityName,
    String? slotSummary,
    DateTime? batDau,
    DateTime? ketThuc,
  }) async {
    final json = await _client.postJson(
      '/api/tien-ich/$facilityId/dat-cho',
      data: {
        'khungGioId': khungGioId,
        'soLuong': soLuong,
      },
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

  Future<List<ElevatorRegistrationModel>> getElevatorRegistrations() async {
    final json = await _client.getJson('/api/thang-may/dang-ky');
    final data = json['duLieu'];
    if (data is! List) return [];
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
    final data = json['duLieu'];
    if (data is! List) return [];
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
