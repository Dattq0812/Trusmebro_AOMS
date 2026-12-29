import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/payment/presentation/simulated_transfer_dialog.dart';

class PaymentCreateScreen extends ConsumerStatefulWidget {
  final int invoiceId;

  const PaymentCreateScreen({super.key, required this.invoiceId});

  @override
  ConsumerState<PaymentCreateScreen> createState() =>
      _PaymentCreateScreenState();
}

class _PaymentCreateScreenState extends ConsumerState<PaymentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _txCodeController;
  final _noteController = TextEditingController();
  String _method = 'CHUYEN_KHOAN';
  bool _isSubmitting = false;

  static const _methods = [
    (
      'CHUYEN_KHOAN',
      'Chuyển khoản ngân hàng',
      'QR thử nghiệm; chỉ xác nhận giả lập khi chế độ thử nghiệm được bật.',
      Icons.account_balance_outlined,
    ),
    (
      'TIEN_MAT',
      'Tiền mặt tại quầy',
      'Gửi yêu cầu để Ban quản lý đối soát và duyệt thủ công.',
      Icons.payments_outlined,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _txCodeController = TextEditingController(text: _generateTxCode());
  }

  String _generateTxCode() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return 'AOMS-HD${widget.invoiceId}-$ts';
  }

  @override
  void dispose() {
    _txCodeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _showAutoApprovedDialog(PaymentModel payment) async {
    final transfer = payment.thongTinChuyenKhoan;
    final receipt = payment.bienLai;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final colors = dialogContext.appColors;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.verified_rounded, color: colors.success),
              const SizedBox(width: 8),
              const Expanded(child: Text('Thanh toán thành công')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.thanhToanGiaLap
                      ? 'Giao dịch chuyển khoản giả lập đã được xác nhận tự động và phát hành biên lai.'
                      : 'Giao dịch đã được duyệt và hóa đơn đã chuyển sang Đã thanh toán.',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                if (receipt != null) ...[
                  InfoRow(label: 'Số biên lai', value: receipt.soBienLai),
                  InfoRow(
                    label: 'Số tiền',
                    value: formatCurrency(receipt.soTien),
                    valueStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.success,
                    ),
                  ),
                ],
                if (transfer != null) ...[
                  const Divider(height: 18),
                  Text(
                    'Thông tin chuyển khoản${transfer.laDuLieuMau ? ' (mẫu)' : ''}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InfoRow(label: 'Ngân hàng', value: transfer.nganHang),
                  InfoRow(label: 'Số tài khoản', value: transfer.soTaiKhoan),
                  InfoRow(label: 'Chủ tài khoản', value: transfer.chuTaiKhoan),
                  InfoRow(label: 'Nội dung', value: transfer.noiDung),
                ],
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hoàn tất'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit(InvoiceModel invoice) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final payment = await ref
          .read(paymentApiProvider)
          .createPayment(
            hoaDonId: invoice.id,
            maGiaoDich: _method == 'TIEN_MAT'
                ? _txCodeController.text.trim()
                : null,
            soTien: invoice.tongTien,
            phuongThuc: _method,
            ghiChu: _noteController.text.trim(),
          );

      ref.invalidate(invoicesProvider);
      ref.invalidate(allInvoicesProvider);
      ref.invalidate(debtsProvider);
      ref.invalidate(paymentsProvider);
      ref.invalidate(invoiceDetailProvider(invoice.id));
      ref.invalidate(receiptProvider(invoice.id));

      if (!mounted) return;
      if (payment.thanhToanGiaLap) {
        if (payment.thongTinChuyenKhoan == null) {
          throw const ApiException(
            'Giao dịch đã được tạo nhưng thiếu thông tin QR. Vui lòng kiểm tra lịch sử hoặc liên hệ quản lý.',
          );
        }
        await showSimulatedTransferDialog(context, payment);
      } else {
        showAppSnackBar(
          context,
          _method == 'TIEN_MAT'
              ? 'Đã gửi yêu cầu thanh toán tiền mặt. Chờ Ban quản lý duyệt.'
              : 'Đã gửi yêu cầu chuyển khoản. Chế độ QR giả lập chưa bật; chờ Ban quản lý duyệt.',
          isSuccess: true,
        );
      }
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final invoiceAsync = ref.watch(invoiceDetailProvider(widget.invoiceId));

    return Scaffold(
      appBar: AppBar(title: const Text('Thanh toán hóa đơn')),
      body: invoiceAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải thông tin hóa đơn...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () =>
              ref.invalidate(invoiceDetailProvider(widget.invoiceId)),
        ),
        data: (invoice) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hóa đơn ${formatMonthLabel(invoice.thang)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: colors.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          InfoRow(
                            label: 'Căn hộ',
                            value: '${invoice.maCanHo} • ${invoice.tenToaNha}',
                          ),
                          InfoRow(
                            label: 'Hạn nộp',
                            value: formatDate(invoice.hanNop),
                          ),
                          if (invoice.hasPenalty) ...[
                            if (invoice.tienGoc != null)
                              InfoRow(
                                label: 'Tiền gốc',
                                value: formatCurrency(invoice.tienGoc!),
                              ),
                            InfoRow(
                              label: 'Phụ thu quá hạn',
                              value: formatCurrency(invoice.tienPhat),
                              valueStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.danger,
                              ),
                            ),
                          ],
                          const Divider(height: 18),
                          InfoRow(
                            label: 'Số tiền cần thanh toán',
                            value: formatCurrency(invoice.tongTien),
                            valueStyle: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Phương thức thanh toán',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._methods.map((item) {
                    final (code, label, desc, icon) = item;
                    final selected = _method == code;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _isSubmitting
                            ? null
                            : () => setState(() => _method = code),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.primarySoft
                                : colors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? colors.primary : colors.border,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  icon,
                                  color: selected
                                      ? colors.primary
                                      : colors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? colors.primary
                                            : colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      desc,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? colors.primary
                                    : colors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 14),
                  if (_method == 'TIEN_MAT') ...[
                    Text(
                      'Mã giao dịch / Mã tham chiếu',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _txCodeController,
                      enabled: !_isSubmitting,
                      maxLength: 100,
                      decoration: InputDecoration(
                        hintText: 'Nhập mã giao dịch tham chiếu',
                        suffixIcon: IconButton(
                          tooltip: 'Tạo mã ngẫu nhiên',
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  _txCodeController.text = _generateTxCode();
                                },
                          icon: const Icon(Icons.autorenew_rounded),
                        ),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Vui lòng nhập mã giao dịch';
                        }
                        if (text.length > 100) {
                          return 'Mã giao dịch tối đa 100 ký tự';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'Ghi chú (tùy chọn)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _noteController,
                    enabled: !_isSubmitting,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'VD: Đã thanh toán phí quản lý tháng này',
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: (!invoice.canSubmitPayment || _isSubmitting)
                          ? null
                          : () => _submit(invoice),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _method == 'CHUYEN_KHOAN'
                                  ? 'TẠO GIAO DỊCH CHUYỂN KHOẢN'
                                  : 'GỬI YÊU CẦU THANH TOÁN TIỀN MẶT',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
