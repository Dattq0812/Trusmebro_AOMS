import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';

class ApartmentApi {
  final ApiClient _client;

  const ApartmentApi(this._client);

  Future<List<ApartmentModel>> getMyApartments() async {
    final json = await _client.getJson('/api/can-ho');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách căn hộ từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(ApartmentModel.fromJson)
        .toList();
  }

  Future<ApartmentModel> getApartmentDetail(int id) async {
    final json = await _client.getJson('/api/can-ho/$id');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin chi tiết căn hộ.');
    }
    return ApartmentModel.fromJson(data);
  }

  Future<List<FeeItemModel>> getBuildingFees() async {
    final json = await _client.getJson('/api/khoan-phi');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách căn hộ từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(FeeItemModel.fromJson)
        .toList();
  }
}
