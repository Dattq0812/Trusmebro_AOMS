import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/features/visitors/domain/visitor_model.dart';

class VisitorApi {
  final ApiClient _client;

  const VisitorApi(this._client);

  Future<List<VisitorModel>> getVisitors() async {
    final json = await _client.getJson('/api/khach-tham');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách khách thăm từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(VisitorModel.fromJson)
        .toList();
  }

  Future<VisitorModel> createVisitor({
    required int canHoId,
    required String tenKhach,
    required DateTime batDau,
    required DateTime ketThuc,
    String? giayTo,
    String? ghiChu,
  }) async {
    final body = <String, dynamic>{
      'canHoId': canHoId,
      'tenKhach': tenKhach.trim(),
      'batDau': formatIsoWithOffset(batDau),
      'ketThuc': formatIsoWithOffset(ketThuc),
    };
    if (giayTo != null && giayTo.trim().isNotEmpty) {
      body['giayTo'] = giayTo.trim();
    }
    if (ghiChu != null && ghiChu.trim().isNotEmpty) {
      body['ghiChu'] = ghiChu.trim();
    }

    final json = await _client.postJson('/api/khach-tham', data: body);
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin khách thăm vừa tạo.');
    }
    return VisitorModel.fromJson(data);
  }
}
