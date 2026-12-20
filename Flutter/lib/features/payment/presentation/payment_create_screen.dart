import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';

class PaymentCreateScreen extends ConsumerStatefulWidget {
  final int invoiceId;

  const PaymentCreateScreen({
    super.key,
    required this.invoiceId,
  });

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
    ('CHUYEN_KHOAN', 'Chuyển khoản ngân hàng', Icons.account_balance_outlined),
    ('VI_DIEN_TU', 'Ví điện tử', Icons.account_balance_wallet_outlined),
    ('TIEN_MAT', 'Tiền mặt tại quầy', Icons.payments_outlined),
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

  Future<void> _submit(InvoiceModel invoice) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await ref.read(paymentApiProvider).createPayment(
            hoaDonId: invoice.id,
            maGiaoDich: _txCodeController.text.trim(),
            soTien: invoice.tongTien,
            phuongThuc: _method,
            ghiChu: _noteController.text.trim(),
          );

      ref.invalidate(invoicesProvider);
      ref.invalidate(allInvoicesProvider);
      ref.invalidate(debtsProvider);
      ref.invalidate(paymentsProvider);
      ref.invalidate(invoiceDetailProvider(invoice.id));

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Đã gửi yêu cầu thanh toán thành công. Chờ Ban quản lý duyệt.',
        isSuccess: true,
      );
      context.pop();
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
    final invoiceAsync = ref.watch(invoiceDetailProvider(widget.invoiceId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yêu cầu thanh toán'),
      ),
      body: invoiceAsync.when(
        loading: () => const LoadingView(message: 'Đang tải thông tin hóa đơn...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(invoiceDetailProvider(widget.invoiceId)),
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
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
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
                          const Divider(height: 18),
                          InfoRow(
                            label: 'Số tiền cần thanh toán',
                            value: formatCurrency(invoice.tongTien),
                            valueStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Phương thức thanh toán',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._methods.map((item) {
                    final (code, label, icon) = item;
                    final selected = _method == code;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _isSubmitting
                            ? null
                            : () => setState(() => _method = code),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primarySoft
                                : AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.primary
                                  : AppTheme.border,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icon,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? AppTheme.primary
                                        : AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  const Text(
                    'Mã giao dịch / Mã tham chiếu',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _txCodeController,
                    enabled: !_isSubmitting,
                    maxLength: 100,
                    decoration: InputDecoration(
                      hintText: 'Nhập mã giao dịch chuyển khoản',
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
                  const SizedBox(height: 12),
                  const Text(
                    'Ghi chú (tùy chọn)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _noteController,
                    enabled: !_isSubmitting,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'VD: Đã chuyển khoản qua Vietcombank lúc 14:30',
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
                          : const Text('GỬI YÊU CẦU THANH TOÁN'),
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
