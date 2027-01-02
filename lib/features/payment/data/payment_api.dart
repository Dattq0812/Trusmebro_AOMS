import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/payment/domain/simulated_transfer_qr.dart';

Future<PaymentModel> confirmScannedSimulatedPayment(
  PaymentApi api,
  String qr,
) async {
  final payments = await api.getPayments();
  final matches = payments.where(
    (payment) =>
        payment.thanhToanGiaLap &&
        payment.phuongThuc == 'CHUYEN_KHOAN' &&
        payment.thongTinChuyenKhoan?.laDuLieuMau == true &&
        (payment.trangThai == 'CHO_XAC_NHAN' ||
            payment.trangThai == 'DA_DUYET') &&
        buildDemoTransferQr(payment) == qr,
  );
  if (matches.length != 1) {
    throw const ApiException(
      'QR không hợp lệ hoặc không thuộc giao dịch giả lập của tài khoản này.',
    );
  }
  return api.confirmSimulatedPayment(matches.single.id);
}

class PaymentApi {
  final ApiClient _client;

  const PaymentApi(this._client);

  Future<List<PaymentModel>> getPayments() async {
    final json = await _client.getJson('/api/thanh-toan');
    final data = json['duLieu'];
    if (data is! List) {
      throw const ApiException(
        'Dữ liệu danh sách giao dịch từ máy chủ không đúng định dạng.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(PaymentModel.fromJson)
        .toList();
  }

  Future<PaymentModel> createPayment({
    required int hoaDonId,
    String? maGiaoDich,
    required double soTien,
    required String phuongThuc,
    String? ghiChu,
  }) async {
    final body = <String, dynamic>{
      'hoaDonId': hoaDonId,
      'soTien': soTien,
      'phuongThuc': phuongThuc.trim(),
    };
    if (maGiaoDich != null && maGiaoDich.trim().isNotEmpty) {
      body['maGiaoDich'] = maGiaoDich.trim();
    }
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

  Future<PaymentModel> confirmSimulatedPayment(int id) async {
    final json = await _client.patchJson(
      '/api/thanh-toan/$id/xac-nhan-gia-lap',
    );
    final data = json['duLieu'];
    if (data is! Map<String, dynamic> ||
        data['thanhToan'] is! Map<String, dynamic> ||
        data['bienLai'] is! Map<String, dynamic>) {
      throw const ApiException('Không đọc được kết quả xác nhận giả lập.');
    }
    return PaymentModel.fromJson({
      ...data['thanhToan'] as Map<String, dynamic>,
      'bienLai': data['bienLai'],
    });
  }
}
