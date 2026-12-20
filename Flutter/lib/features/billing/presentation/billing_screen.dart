import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/payment/domain/payment_model.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hóa đơn & Thanh toán'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primary,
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
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(billingMonthFilterProvider);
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
                      ? 'Hiển thị tất cả hóa đơn'
                      : 'Bộ lọc: ${formatMonthLabel(selectedMonth)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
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
              data: (invoices) {
                if (invoices.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 60),
                      EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'Chưa có hóa đơn nào',
                        subtitle: selectedMonth == null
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
                    return _InvoiceCard(invoice: invoices[index]);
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
          final overdueCount = debts.where((item) => item.isOverdue).length;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.navy, Color(0xFF1D4ED8)],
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
                    Text(
                      '${debts.length} hóa đơn chưa hoàn tất'
                      '${overdueCount > 0 ? ' • $overdueCount hóa đơn quá hạn' : ''}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...debts.map(
                (invoice) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _InvoiceCard(invoice: invoice),
                ),
              ),
            ],
          );
        },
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

class _InvoiceCard extends StatelessWidget {
  final InvoiceModel invoice;

  const _InvoiceCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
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
                children: [
                  Expanded(
                    child: Text(
                      formatMonthLabel(invoice.thang),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                  ),
                  StatusBadge(code: invoice.trangThai),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Căn hộ ${invoice.maCanHo} • ${invoice.tenToaNha}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hạn nộp',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatDate(invoice.hanNop),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: invoice.isOverdue
                                ? AppTheme.danger
                                : AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Tổng tiền',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatCurrency(invoice.tongTien),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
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
                children: [
                  Expanded(
                    child: Text(
                      payment.maGiaoDich,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                        fontSize: 15,
                      ),
                    ),
                  ),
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
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                  fontSize: 14,
                ),
              ),
              InfoRow(
                label: 'Phương thức',
                value: payment.phuongThucLabel,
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
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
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
