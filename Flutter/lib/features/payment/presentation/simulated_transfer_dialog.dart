import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';

String buildDemoTransferQr(PaymentModel payment) {
  String field(String id, String value) =>
      '$id${value.length.toString().padLeft(2, '0')}$value';

  final account = field('00', '000000') + field('01', '0000000000');
  final merchant =
      field('00', 'A000000727') +
      field('01', account) +
      field('02', 'QRIBFTTA');
  final amount = payment.soTien
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.?0+$'), '');
  final payload =
      '${field('00', '01')}${field('01', '12')}'
      '${field('38', merchant)}${field('53', '704')}${field('54', amount)}'
      '${field('58', 'VN')}${field('62', field('08', payment.maGiaoDich))}6304';
  var crc = 0xffff;
  for (final byte in payload.codeUnits) {
    crc ^= byte << 8;
    for (var i = 0; i < 8; i++) {
      crc = ((crc << 1) ^ ((crc & 0x8000) != 0 ? 0x1021 : 0)) & 0xffff;
    }
  }
  return '$payload${crc.toRadixString(16).padLeft(4, '0').toUpperCase()}';
}

Future<void> showSimulatedTransferDialog(
  BuildContext context,
  PaymentModel payment,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SimulatedTransferDialog(payment: payment),
  );
}

class _SimulatedTransferDialog extends ConsumerStatefulWidget {
  final PaymentModel payment;
  const _SimulatedTransferDialog({required this.payment});

  @override
  ConsumerState<_SimulatedTransferDialog> createState() =>
      _SimulatedTransferDialogState();
}

class _SimulatedTransferDialogState
    extends ConsumerState<_SimulatedTransferDialog> {
  bool _busy = false;
  PaymentModel? _confirmed;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(paymentApiProvider)
          .confirmSimulatedPayment(widget.payment.id);
      ref.invalidate(invoicesProvider);
      ref.invalidate(allInvoicesProvider);
      ref.invalidate(debtsProvider);
      ref.invalidate(paymentsProvider);
      ref.invalidate(invoiceDetailProvider(widget.payment.hoaDonId));
      ref.invalidate(receiptProvider(widget.payment.hoaDonId));
      if (mounted) setState(() => _confirmed = result);
    } catch (error) {
      if (mounted) showAppSnackBar(context, error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final payment = widget.payment;
    final transfer = payment.thongTinChuyenKhoan!;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Chuyển khoản GIẢ LẬP'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chỉ thử nghiệm: không chuyển tiền thật. QR dùng mã ngân hàng không có thật, không dùng để thanh toán. Quét QR không xác nhận giao dịch.',
              ),
              if (_confirmed == null) ...[
                Center(
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: QrImageView(
                      data: buildDemoTransferQr(payment),
                      size: 220,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                InfoRow(label: 'Ngân hàng', value: transfer.nganHang),
                InfoRow(label: 'Tài khoản mẫu', value: transfer.soTaiKhoan),
                InfoRow(label: 'Chủ tài khoản', value: transfer.chuTaiKhoan),
                InfoRow(label: 'Nội dung', value: transfer.noiDung),
                InfoRow(
                  label: 'Số tiền giả lập',
                  value: formatCurrency(payment.soTien),
                ),
              ] else ...[
                const SizedBox(height: 12),
                const Text(
                  'Đã xác nhận giả lập; không có tiền thật được xác minh.',
                ),
                InfoRow(
                  label: 'Biên lai giả lập',
                  value: _confirmed!.bienLai!.soBienLai,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(_confirmed == null ? 'Để sau' : 'Đóng'),
          ),
          if (_confirmed == null)
            ElevatedButton(
              onPressed: _busy ? null : _confirm,
              child: Text(_busy ? 'Đang xác nhận...' : 'Xác nhận GIẢ LẬP'),
            ),
        ],
      ),
    );
  }
}
