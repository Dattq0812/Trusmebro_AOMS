import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';

class IncidentApi {
  final ApiClient _client;

  const IncidentApi(this._client);

  Future<List<IncidentModel>> getIncidents({String? trangThai}) async {
    final json = await _client.getJson(
      '/api/su-co',
      queryParameters: trangThai != null && trangThai.isNotEmpty
          ? {'trangThai': trangThai}
          : null,
    );
    final data = json['duLieu'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(IncidentModel.fromJson)
        .toList();
  }

  Future<IncidentModel> getIncidentDetail(int id) async {
    final json = await _client.getJson('/api/su-co/$id');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin chi tiết sự cố.');
    }
    return IncidentModel.fromJson(data);
  }

  Future<IncidentModel> createIncident({
    required int canHoId,
    required String tieuDe,
    required String moTa,
    String? danhMuc,
  }) async {
    final body = <String, dynamic>{
      'canHoId': canHoId,
      'tieuDe': tieuDe.trim(),
      'moTa': moTa.trim(),
    };
    if (danhMuc != null && danhMuc.trim().isNotEmpty) {
      body['danhMuc'] = danhMuc.trim();
    }

    final json = await _client.postJson('/api/su-co', data: body);
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin sự cố vừa tạo.');
    }
    return IncidentModel.fromJson(data);
  }

  Future<IncidentRatingModel> rateIncident({
    required int incidentId,
    required int diem,
    String? nhanXet,
  }) async {
    final body = <String, dynamic>{
      'diem': diem,
    };
    if (nhanXet != null && nhanXet.trim().isNotEmpty) {
      body['nhanXet'] = nhanXet.trim();
    }

    final json = await _client.postJson(
      '/api/su-co/$incidentId/danh-gia',
      data: body,
    );
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được phản hồi đánh giá.');
    }
    return IncidentRatingModel.fromJson(data);
  }
}
