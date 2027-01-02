import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';
import 'package:flutter_apt/features/payment/presentation/simulated_transfer_dialog.dart';
import 'package:flutter_apt/features/payment/presentation/simulated_transfer_scanner.dart';

class BillingScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const BillingScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void didUpdateWidget(covariant BillingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      final target = widget.initialTab.clamp(0, 2);
      if (_tabController.index != target) {
        _tabController.animateTo(target);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hóa đơn & Thanh toán'),
        actions: [
          IconButton(
            tooltip: 'Quét QR thanh toán giả lập',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SimulatedTransferScanner(),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: colors.primary,
          unselectedLabelColor: colors.textSecondary,
          indicatorColor: colors.primary,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'Hóa đơn'),
            Tab(text: 'Công nợ'),
            Tab(text: 'Giao dịch'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _InvoicesTab(),
          _DebtsTab(),
          _PaymentsTab(),
        ],
      ),
    );
  }
}

class _InvoicesTab extends ConsumerWidget {
  const _InvoicesTab();

  static const _statusFilters = <(String?, String)>[
    (null, 'Tất cả'),
    ('QUA_HAN', 'Quá hạn'),
    ('SAP_DEN_HAN', 'Sắp đến hạn'),
    ('CHUA_THANH_TOAN', 'Chưa thanh toán'),
    ('CHO_DUYET', 'Chờ duyệt'),
    ('CHO_XAC_NHAN', 'Chờ xác nhận'),
    ('DA_THANH_TOAN', 'Đã thanh toán'),
  ];

  Future<void> _pickMonth(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final currentFilter = ref.read(billingMonthFilterProvider);
    int selectedYear = now.year;
    int selectedMonth = now.month;

    if (currentFilter != null) {
      final parts = currentFilter.split('-');
      if (parts.length == 2) {
        selectedYear = int.tryParse(parts[0]) ?? now.year;
        selectedMonth = int.tryParse(parts[1]) ?? now.month;
      }
    }

    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.appColors;
            return AlertDialog(
              title: const Text('Lọc hóa đơn theo tháng'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () =>
                            setDialogState(() => selectedYear -= 1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        'Năm $selectedYear',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.navy,
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setDialogState(() => selectedYear += 1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(12, (index) {
                      final m = index + 1;
                      final isSelected = m == selectedMonth;
                      return ChoiceChip(
                        label: Text('Th $m'),
                        selected: isSelected,
                        onSelected: (_) =>
                            setDialogState(() => selectedMonth = m),
                      );
                    }),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(''),
                  child: const Text('Tất cả'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final mm = selectedMonth.toString().padLeft(2, '0');
                    Navigator.of(dialogContext).pop('$selectedYear-$mm');
                  },
                  child: const Text('Áp dụng'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;
    ref
        .read(billingMonthFilterProvider.notifier)
        .setMonth(result.isEmpty ? null : result);
  }

  List<InvoiceModel> _applyStatusFilter(
    List<InvoiceModel> items,
    String? statusFilter,
  ) {
    if (statusFilter == null) return items;
    if (statusFilter == 'SAP_DEN_HAN') {
      return items.where((inv) => inv.isDueSoon).toList();
    }
    return items.where((inv) => inv.effectiveStatus == statusFilter).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final selectedMonth = ref.watch(billingMonthFilterProvider);
    final selectedStatus = ref.watch(billingStatusFilterProvider);
    final invoicesAsync = ref.watch(invoicesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedMonth == null
                      ? 'Hiển thị tất cả kỳ hóa đơn'
                      : 'Kỳ: ${formatMonthLabel(selectedMonth)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              if (selectedMonth != null)
                TextButton(
                  onPressed: () => ref
                      .read(billingMonthFilterProvider.notifier)
                      .setMonth(null),
                  child: const Text('Xóa lọc'),
                ),
              OutlinedButton.icon(
                onPressed: () => _pickMonth(context, ref),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: Text(selectedMonth ?? 'Chọn tháng'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            itemCount: _statusFilters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (code, label) = _statusFilters[index];
              return ChoiceChip(
                label: Text(label),
                selected: selectedStatus == code,
                onSelected: (_) => ref
                    .read(billingStatusFilterProvider.notifier)
                    .setStatus(code),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(invoicesProvider);
              await ref.read(invoicesProvider.future);
            },
            child: invoicesAsync.when(
              loading: () =>
                  const LoadingView(message: 'Đang tải danh sách hóa đơn...'),
              error: (error, _) => ErrorStateView(
                error: error,
                onRetry: () => ref.invalidate(invoicesProvider),
              ),
              data: (allInvoices) {
                final invoices =
                    _applyStatusFilter(allInvoices, selectedStatus);
                if (invoices.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 60),
                      EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'Không có hóa đơn phù hợp',
                        subtitle: selectedStatus != null
                            ? 'Không tìm thấy hóa đơn ở trạng thái đang lọc.'
                            : selectedMonth == null
                                ? 'Các hóa đơn phí hàng tháng của căn hộ sẽ hiển thị tại đây.'
                                : 'Không có hóa đơn nào trong ${formatMonthLabel(selectedMonth)}.',
                      ),
                    ],
                  );
                }

                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  itemCount: invoices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return InvoiceSummaryCard(invoice: invoices[index]);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _DebtsTab extends ConsumerWidget {
  const _DebtsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtsAsync = ref.watch(debtsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(debtsProvider);
        await ref.read(debtsProvider.future);
      },
      child: debtsAsync.when(
        loading: () => const LoadingView(message: 'Đang tải công nợ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(debtsProvider),
        ),
        data: (debts) {
          if (debts.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Không có công nợ tồn đọng',
                  subtitle: 'Tất cả hóa đơn căn hộ của bạn đã được thanh toán.',
                ),
              ],
            );
          }

          final totalDebt =
              debts.fold<double>(0, (sum, item) => sum + item.tongTien);
          final totalPenalty =
              debts.fold<double>(0, (sum, item) => sum + item.tienPhat);
          final overdueCount = debts.where((item) => item.isOverdue).length;
          final dueSoonCount = debts.where((item) => item.isDueSoon).length;
          final pendingCount =
              debts.where((item) => item.isPendingApproval).length;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: overdueCount > 0
                        ? const [Color(0xFF991B1B), Color(0xFFDC2626)]
                        : const [AppTheme.navy, Color(0xFF1D4ED8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng công nợ chưa thanh toán',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatCurrency(totalDebt),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _DebtSummaryPill(label: '${debts.length} hóa đơn'),
                        if (overdueCount > 0)
                          _DebtSummaryPill(label: '$overdueCount quá hạn'),
                        if (dueSoonCount > 0)
                          _DebtSummaryPill(label: '$dueSoonCount sắp đến hạn'),
                        if (pendingCount > 0)
                          _DebtSummaryPill(
                            label: '$pendingCount chờ xử lý',
                          ),
                        if (totalPenalty > 0)
                          _DebtSummaryPill(
                            label: 'Phạt ${formatCurrency(totalPenalty)}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...debts.map(
                (invoice) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InvoiceSummaryCard(invoice: invoice),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DebtSummaryPill extends StatelessWidget {
  final String label;

  const _DebtSummaryPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(paymentsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(paymentsProvider);
        await ref.read(paymentsProvider.future);
      },
      child: paymentsAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải lịch sử giao dịch...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(paymentsProvider),
        ),
        data: (payments) {
          if (payments.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Chưa có giao dịch thanh toán',
                  subtitle:
                      'Các yêu cầu thanh toán bạn gửi cho Ban quản lý sẽ hiển thị tại đây.',
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            itemCount: payments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _PaymentCard(payment: payments[index]),
          );
        },
      ),
    );
  }
}

class InvoiceSummaryCard extends StatelessWidget {
  final InvoiceModel invoice;

  const InvoiceSummaryCard({super.key, required this.invoice});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final overdueDays = invoice.overdueDays;
    final daysLeft = invoice.daysUntilDue;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/billing/${invoice.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      formatMonthLabel(invoice.thang),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(code: invoice.effectiveStatus),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Căn hộ ${invoice.maCanHo} • ${invoice.tenToaNha}',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
              ),
              if (overdueDays > 0 || invoice.isDueSoon || invoice.hasPenalty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (overdueDays > 0 || invoice.isDueSoon)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: overdueDays > 0
                              ? colors.dangerSoft
                              : colors.warningSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              overdueDays > 0
                                  ? Icons.warning_amber_rounded
                                  : Icons.schedule_rounded,
                              size: 15,
                              color: overdueDays > 0
                                  ? colors.danger
                                  : colors.warning,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                overdueDays > 0
                                    ? 'Quá hạn $overdueDays ngày'
                                    : daysLeft == 0
                                        ? 'Đến hạn hôm nay'
                                        : 'Còn $daysLeft ngày đến hạn',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: overdueDays > 0
                                      ? colors.danger
                                      : colors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (invoice.maCanhBao != null)
                      StatusBadge(code: invoice.maCanhBao!),
                    if (invoice.hasPenalty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.dangerSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Phụ thu: ${formatCurrency(invoice.tienPhat)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.danger,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hạn nộp',
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatDate(invoice.hanNop),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: invoice.isOverdue
                                ? colors.danger
                                : colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Tổng tiền',
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatCurrency(invoice.tongTien),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;

  const _PaymentCard({required this.payment});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/billing/${payment.hoaDonId}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      payment.maGiaoDich,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(code: payment.trangThai),
                ],
              ),
              const SizedBox(height: 8),
              InfoRow(
                label: 'Hóa đơn',
                value: '#${payment.hoaDonId}',
              ),
              InfoRow(
                label: 'Số tiền',
                value: formatCurrency(payment.soTien),
                valueStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colors.primary,
                  fontSize: 14,
                ),
              ),
              InfoRow(
                label: 'Phương thức',
                value:
                    '${payment.phuongThucLabel}${payment.thanhToanGiaLap ? ' (GIẢ LẬP)' : ''}',
              ),
              if (payment.thanhToanGiaLap &&
                  payment.trangThai == 'CHO_XAC_NHAN' &&
                  payment.thongTinChuyenKhoan != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          showSimulatedTransferDialog(context, payment),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: const Text('Xem QR và xác nhận giả lập'),
                    ),
                  ),
                ),
              InfoRow(
                label: 'Thời gian gửi',
                value: formatDateTime(payment.taoLuc),
              ),
              if (payment.duyetLuc != null)
                InfoRow(
                  label: 'Thời gian xử lý',
                  value: formatDateTime(payment.duyetLuc),
                ),
              if (payment.ghiChu != null && payment.ghiChu!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Ghi chú: ${payment.ghiChu}',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
