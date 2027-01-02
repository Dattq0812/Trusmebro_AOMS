import 'package:flutter/material.dart';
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
    final colors = context.appColors;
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
            final overdueDays = invoice.overdueDays;
            final daysLeft = invoice.daysUntilDue;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (overdueDays > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.dangerSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: colors.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            invoice.ngayPhatHanh != null
                                ? 'Hóa đơn đã quá hạn $overdueDays ngày (quá 15 ngày kể từ ngày phát hành ${formatDate(invoice.ngayPhatHanh)}). Vui lòng thanh toán sớm.'
                                : 'Hóa đơn đã quá hạn $overdueDays ngày (hạn nộp ${formatDate(invoice.hanNop)}). Vui lòng thanh toán sớm.',
                            style: TextStyle(
                              color: colors.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else if (invoice.isDueSoon) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.warningSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            daysLeft == 0
                                ? 'Hóa đơn đến hạn thanh toán trong hôm nay.'
                                : 'Hóa đơn sắp đến hạn thanh toán (còn $daysLeft ngày).',
                            style: TextStyle(
                              color: colors.warning,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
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
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: colors.navy,
                                ),
                              ),
                            ),
                            StatusBadge(code: invoice.effectiveStatus),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 8),
                        InfoRow(label: 'Căn hộ', value: invoice.maCanHo),
                        InfoRow(label: 'Tòa nhà', value: invoice.tenToaNha),
                        if (invoice.ngayPhatHanh != null)
                          InfoRow(
                            label: 'Ngày phát hành',
                            value: formatDate(invoice.ngayPhatHanh),
                          ),
                        InfoRow(
                          label: 'Hạn nộp',
                          value: formatDate(invoice.hanNop),
                          valueStyle: invoice.isOverdue
                              ? TextStyle(
                                  color: colors.danger,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                )
                              : null,
                        ),
                        InfoRow(
                          label: 'Nguồn phát hành',
                          value: invoice.isAutoIssued
                              ? 'Tự động theo hợp đồng'
                              : 'Phát hành thủ công',
                        ),
                        if (invoice.hopDongId != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => context
                                    .push('/contracts/${invoice.hopDongId}'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.description_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  'Xem hợp đồng #${invoice.hopDongId}',
                                ),
                              ),
                            ),
                          ),
                        if (invoice.maCanhBao != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Cấp cảnh báo',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              StatusBadge(code: invoice.maCanhBao!),
                            ],
                          ),
                        ],
                        if (invoice.hasPenalty) ...[
                          const SizedBox(height: 6),
                          if (invoice.tienGoc != null)
                            InfoRow(
                              label: 'Tiền gốc',
                              value: formatCurrency(invoice.tienGoc!),
                            ),
                          InfoRow(
                            label: 'Phụ thu quá hạn',
                            value: formatCurrency(invoice.tienPhat),
                            valueStyle: TextStyle(
                              color: colors.danger,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        const Divider(),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Tổng thanh toán',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: colors.navy,
                                ),
                              ),
                            ),
                            Text(
                              formatCurrency(invoice.tongTien),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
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
                      ? Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            'Chưa có dòng chi tiết khoản phí.',
                            style: TextStyle(color: colors.textSecondary),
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
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  invoice.chiTiet[i].tenKhoan,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    color: invoice
                                                            .chiTiet[i].isPenalty
                                                        ? colors.danger
                                                        : colors.navy,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              if (invoice.chiTiet[i].isPenalty)
                                                Padding(
                                                  padding: const EdgeInsets.only(
                                                    left: 6,
                                                  ),
                                                  child: StatusBadge(
                                                    code: 'QUA_HAN',
                                                    customLabel: 'Phụ thu',
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'SL: ${formatNumber(invoice.chiTiet[i].soLuong)} × ${formatCurrency(invoice.chiTiet[i].donGia)}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      formatCurrency(
                                        invoice.chiTiet[i].thanhTien,
                                      ),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: colors.textPrimary,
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
                      color: colors.infoSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.hourglass_top_rounded, color: colors.info),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            invoice.effectiveStatus == 'CHO_XAC_NHAN'
                                ? 'Hóa đơn đang có yêu cầu thanh toán chờ xác nhận (đã khóa thanh toán và miễn tính thêm phụ thu). Xem lịch sử giao dịch để tiếp tục nếu là chuyển khoản giả lập.'
                                : 'Hóa đơn đang có yêu cầu thanh toán chờ Ban quản lý duyệt (đã khóa thanh toán và miễn tính thêm phụ thu).',
                            style: TextStyle(
                              color: colors.info,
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
    final colors = context.appColors;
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
            style: TextStyle(color: colors.textSecondary),
          ),
        ),
      ),
      data: (receipt) {
        return Card(
          color: colors.successSoft.withValues(alpha: 0.55),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      color: colors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        receipt.thanhToanGiaLap
                            ? 'Biên lai GIẢ LẬP — không xác nhận tiền thật'
                            : 'Đã phát hành biên lai',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.success,
                          fontSize: 15,
                        ),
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
