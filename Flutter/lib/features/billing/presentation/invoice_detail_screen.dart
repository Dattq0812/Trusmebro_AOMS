import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  final int invoiceId;

  const InvoiceDetailScreen({
    super.key,
    required this.invoiceId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(invoiceId));

    return Scaffold(
      appBar: AppBar(
        title: Text('Hóa đơn #$invoiceId'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(invoiceDetailProvider(invoiceId));
          ref.invalidate(receiptProvider(invoiceId));
          await ref.read(invoiceDetailProvider(invoiceId).future);
        },
        child: invoiceAsync.when(
          loading: () =>
              const LoadingView(message: 'Đang tải chi tiết hóa đơn...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(invoiceDetailProvider(invoiceId)),
          ),
          data: (invoice) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatMonthLabel(invoice.thang),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                            StatusBadge(code: invoice.trangThai),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 8),
                        InfoRow(label: 'Căn hộ', value: invoice.maCanHo),
                        InfoRow(label: 'Tòa nhà', value: invoice.tenToaNha),
                        InfoRow(
                          label: 'Hạn nộp',
                          value: formatDate(invoice.hanNop),
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Tổng thanh toán',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navy,
                              ),
                            ),
                            Text(
                              formatCurrency(invoice.tongTien),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Chi tiết các khoản phí'),
                const SizedBox(height: 10),
                Card(
                  child: invoice.chiTiet.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            'Chưa có dòng chi tiết khoản phí.',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < invoice.chiTiet.length; i++) ...[
                              if (i > 0)
                                const Divider(indent: 16, endIndent: 16),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            invoice.chiTiet[i].tenKhoan,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.navy,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'SL: ${formatNumber(invoice.chiTiet[i].soLuong)} × ${formatCurrency(invoice.chiTiet[i].donGia)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      formatCurrency(
                                        invoice.chiTiet[i].thanhTien,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                if (invoice.isPendingApproval)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.infoSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.hourglass_top_rounded, color: AppTheme.info),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Hóa đơn đang có yêu cầu thanh toán chờ Ban quản lý duyệt.',
                            style: TextStyle(
                              color: AppTheme.info,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (invoice.canSubmitPayment)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/billing/${invoice.id}/pay'),
                      icon: const Icon(Icons.payment_rounded),
                      label: const Text('Tạo yêu cầu thanh toán'),
                    ),
                  ),
                if (invoice.isPaid) ...[
                  const SectionHeader(title: 'Biên lai thanh toán'),
                  const SizedBox(height: 10),
                  _ReceiptCard(invoiceId: invoice.id),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReceiptCard extends ConsumerWidget {
  final int invoiceId;

  const _ReceiptCard({required this.invoiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receiptAsync = ref.watch(receiptProvider(invoiceId));

    return receiptAsync.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (error, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Chưa tải được biên lai: $error',
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
      ),
      data: (receipt) {
        return Card(
          color: AppTheme.successSoft.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      color: AppTheme.success,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Đã phát hành biên lai',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InfoRow(label: 'Số biên lai', value: receipt.soBienLai),
                InfoRow(
                  label: 'Số tiền',
                  value: formatCurrency(receipt.soTien),
                ),
                InfoRow(
                  label: 'Phát hành lúc',
                  value: formatDateTime(receipt.phatHanhLuc),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
