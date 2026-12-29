import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/data/payment_api.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';

class SimulatedTransferScanner extends ConsumerStatefulWidget {
  const SimulatedTransferScanner({super.key});

  @override
  ConsumerState<SimulatedTransferScanner> createState() =>
      _SimulatedTransferScannerState();
}

class _SimulatedTransferScannerState
    extends ConsumerState<SimulatedTransferScanner> {
  bool _busy = false;
  String? _error;
  PaymentModel? _confirmed;

  void _onDetect(BarcodeCapture capture) {
    if (_busy || _error != null || _confirmed != null) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _confirm(value);
        return;
      }
    }
  }

  Future<void> _confirm(String value) async {
    setState(() => _busy = true);
    try {
      final payment = await confirmScannedSimulatedPayment(
        ref.read(paymentApiProvider),
        value,
      );
      if (!mounted) return;
      ref.invalidate(invoicesProvider);
      ref.invalidate(allInvoicesProvider);
      ref.invalidate(debtsProvider);
      ref.invalidate(paymentsProvider);
      ref.invalidate(invoiceDetailProvider(payment.hoaDonId));
      ref.invalidate(receiptProvider(payment.hoaDonId));
      setState(() => _confirmed = payment);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.displayMessage);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = _confirmed;
    return Scaffold(
      appBar: AppBar(title: const Text('Quét QR giả lập')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Dùng thiết bị này quét QR hiển thị trên thiết bị khác đã đăng nhập cùng tài khoản. '
              'Đây chỉ là giả lập, không xác minh hay chuyển tiền thật.',
            ),
            const SizedBox(height: 20),
            if (confirmed != null) ...[
              const Text('Đã xác nhận thanh toán GIẢ LẬP.'),
              InfoRow(label: 'Mã giao dịch', value: confirmed.maGiaoDich),
              InfoRow(
                label: 'Biên lai giả lập',
                value: confirmed.bienLai!.soBienLai,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Đóng'),
              ),
            ] else if (_busy) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
              const Text('Đang kiểm tra và xác nhận giao dịch giả lập...'),
            ] else if (_error != null) ...[
              Text(_error!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() => _error = null),
                child: const Text('Quét lại'),
              ),
            ] else ...[
              Expanded(
                child: MobileScanner(
                  onDetect: _onDetect,
                  onDetectError: (error, _) {
                    if (mounted && !_busy) {
                      setState(() => _error = 'Không thể đọc QR: $error');
                    }
                  },
                  errorBuilder: (context, error) => Center(
                    child: Text(
                      'Không thể mở camera (${error.errorCode.name}). '
                      'Hãy cấp quyền camera trong cài đặt và mở lại màn hình.',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
