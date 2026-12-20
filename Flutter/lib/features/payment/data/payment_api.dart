import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';

class PaymentApi {
  final ApiClient _client;

  const PaymentApi(this._client);

  Future<List<PaymentModel>> getPayments() async {
    final json = await _client.getJson('/api/thanh-toan');
    final data = json['duLieu'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(PaymentModel.fromJson)
        .toList();
  }

  Future<PaymentModel> createPayment({
    required int hoaDonId,
    required String maGiaoDich,
    required double soTien,
    required String phuongThuc,
    String? ghiChu,
  }) async {
    final body = <String, dynamic>{
      'hoaDonId': hoaDonId,
      'maGiaoDich': maGiaoDich.trim(),
      'soTien': soTien,
      'phuongThuc': phuongThuc.trim(),
    };
    if (ghiChu != null && ghiChu.trim().isNotEmpty) {
      body['ghiChu'] = ghiChu.trim();
    }

    final json = await _client.postJson('/api/thanh-toan', data: body);
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được thông tin giao dịch vừa tạo.');
    }
    return PaymentModel.fromJson(data);
  }
}
