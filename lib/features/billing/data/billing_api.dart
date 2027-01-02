import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';

class BillingApi {
  final ApiClient _client;

  const BillingApi(this._client);

  Future<List<InvoiceModel>> getInvoices({String? thang}) async {
    final json = await _client.getJson(
      '/api/hoa-don',
      queryParameters: thang != null && thang.isNotEmpty ? {'thang': thang} : null,
    );
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu hóa đơn/công nợ từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(InvoiceModel.fromJson)
        .toList();
  }

  Future<InvoiceModel> getInvoiceDetail(int id) async {
    final json = await _client.getJson('/api/hoa-don/$id');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được chi tiết hóa đơn.');
    }
    return InvoiceModel.fromJson(data);
  }

  Future<List<InvoiceModel>> getDebts() async {
    final json = await _client.getJson('/api/cong-no');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu hóa đơn/công nợ từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(InvoiceModel.fromJson)
        .toList();
  }

  Future<ReceiptModel> getReceipt(int invoiceId) async {
    final json = await _client.getJson('/api/hoa-don/$invoiceId/bien-lai');
    final data = json['duLieu'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Không tìm thấy thông tin biên lai.');
    }
    return ReceiptModel.fromJson(data);
  }
}
