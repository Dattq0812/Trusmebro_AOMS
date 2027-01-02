import 'dart:typed_data';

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
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách sự cố từ máy chủ không đúng định dạng.',
      );
    }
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
    String viTri = 'CAN_HO',
  }) async {
    final body = <String, dynamic>{
      'canHoId': canHoId,
      'tieuDe': tieuDe.trim(),
      'moTa': moTa.trim(),
      'viTri': viTri,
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

  Future<IncidentModel> uploadIncidentPhoto({
    required int incidentId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (bytes.isEmpty) {
      throw const ApiException('Tệp ảnh trống.');
    }
    if (bytes.length > maxIncidentPhotoBytes) {
      throw const ApiException('Ảnh vượt quá dung lượng tối đa 5 MB.');
    }

    final json = await _client.putBytes(
      '/api/su-co/$incidentId/anh',
      bytes,
      contentType: contentType,
    );
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được phản hồi tải ảnh sự cố.');
    }
    return IncidentModel.fromJson(data);
  }

  Future<Uint8List> getIncidentPhoto(int incidentId) {
    return _client.getBytes(
      '/api/su-co/$incidentId/anh',
      accept: 'image/jpeg, image/png, image/webp, */*',
    );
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
