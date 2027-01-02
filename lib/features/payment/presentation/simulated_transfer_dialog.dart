import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/payment/domain/simulated_transfer_qr.dart';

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
  bool _syncing = false;
  ReceiptModel? _confirmed;
  String? _syncError;
  String? _terminalError;
  late final Timer _pollTimer;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _sync());
  }

  @override
  void dispose() {
    _pollTimer.cancel();
    super.dispose();
  }

  void _invalidateBilling() {
    ref.invalidate(invoicesProvider);
    ref.invalidate(allInvoicesProvider);
    ref.invalidate(debtsProvider);
    ref.invalidate(paymentsProvider);
    ref.invalidate(invoiceDetailProvider(widget.payment.hoaDonId));
    ref.invalidate(receiptProvider(widget.payment.hoaDonId));
  }

  Future<void> _sync() async {
    if (_syncing || _busy || _confirmed != null || _terminalError != null) {
      return;
    }
    _syncing = true;
    try {
      final payments = await ref.read(paymentApiProvider).getPayments();
      if (!mounted) return;
      final matches = payments.where((p) => p.id == widget.payment.id);
      if (matches.length != 1) {
        throw StateError('Không tìm thấy giao dịch trong lịch sử.');
      }
      final payment = matches.single;
      if (payment.trangThai == 'DA_DUYET') {
        final receipt = await ref
            .read(billingApiProvider)
            .getReceipt(payment.hoaDonId);
        if (receipt.thanhToanId != payment.id || !receipt.thanhToanGiaLap) {
          throw StateError('Biên lai giả lập không khớp giao dịch.');
        }
        if (!mounted) return;
        _pollTimer.cancel();
        _invalidateBilling();
        setState(() {
          _confirmed = receipt;
          _syncError = null;
        });
      } else if (payment.trangThai != 'CHO_XAC_NHAN') {
        if (!mounted) return;
        _pollTimer.cancel();
        setState(() {
          _terminalError =
              'Giao dịch không còn chờ xác nhận (${payment.trangThai}).';
          _syncError = null;
        });
      } else if (mounted && _syncError != null) {
        setState(() => _syncError = null);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _syncError = 'Không thể cập nhật trạng thái: $error');
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(paymentApiProvider)
          .confirmSimulatedPayment(widget.payment.id);
      if (!mounted) return;
      _pollTimer.cancel();
      _invalidateBilling();
      setState(() => _confirmed = result.bienLai);
    } catch (error) {
      if (mounted) showAppSnackBar(context, error.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String label, String value) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) {
        showAppSnackBar(context, 'Đã sao chép $label.', isSuccess: true);
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'Không thể sao chép: $error', isError: true);
      }
    }
  }

  Widget _copyableInfo(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: InfoRow(label: label, value: value),
        ),
        IconButton(
          tooltip: 'Sao chép $label',
          onPressed: () => _copy(label, value),
          icon: const Icon(Icons.copy_rounded),
        ),
      ],
    );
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
                'Chỉ thử nghiệm: ngân hàng và tài khoản không có thật, không chuyển tiền. '
                'Dùng app cư dân trên thiết bị khác, đăng nhập cùng tài khoản và chọn Quét QR giả lập.',
              ),
              if (_terminalError != null) ...[
                const SizedBox(height: 12),
                Text(_terminalError!),
              ] else if (_confirmed == null) ...[
                const SizedBox(height: 12),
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
                const SizedBox(height: 8),
                _copyableInfo('Ngân hàng mẫu', transfer.nganHang),
                _copyableInfo('Tài khoản mẫu', transfer.soTaiKhoan),
                InfoRow(label: 'Chủ tài khoản', value: transfer.chuTaiKhoan),
                _copyableInfo('Nội dung', transfer.noiDung),
                InfoRow(
                  label: 'Số tiền giả lập',
                  value: formatCurrency(payment.soTien),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Nhập thông tin mẫu thủ công không tự xác nhận; có thể dùng nút giả lập bên dưới.',
                ),
                if (_syncError != null) ...[
                  const SizedBox(height: 6),
                  Text(_syncError!),
                ],
              ] else ...[
                const SizedBox(height: 12),
                const Text(
                  'Đã xác nhận giả lập; không có tiền thật được xác minh.',
                ),
                InfoRow(
                  label: 'Biên lai giả lập',
                  value: _confirmed!.soBienLai,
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
          if (_confirmed == null && _terminalError == null)
            ElevatedButton(
              onPressed: _busy ? null : _confirm,
              child: Text(_busy ? 'Đang xác nhận...' : 'Xác nhận GIẢ LẬP'),
            ),
        ],
      ),
    );
  }
}
