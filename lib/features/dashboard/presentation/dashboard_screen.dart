import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/billing/domain/billing_models.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_provider.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';
import 'package:flutter_apt/features/notifications/domain/notification_model.dart';
import 'package:flutter_apt/features/notifications/presentation/notifications_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(apartmentsProvider);
    ref.invalidate(debtsProvider);
    ref.invalidate(contractsProvider);
    ref.invalidate(allIncidentsProvider);
    ref.invalidate(notificationsProvider);
    await Future.wait([
      ref
          .read(apartmentsProvider.future)
          .catchError((_) => <ApartmentModel>[]),
      ref.read(debtsProvider.future).catchError((_) => <InvoiceModel>[]),
      ref.read(contractsProvider.future).catchError((_) => <ContractModel>[]),
      ref
          .read(allIncidentsProvider.future)
          .catchError((_) => <IncidentModel>[]),
      ref
          .read(notificationsProvider.future)
          .catchError((_) => <NotificationModel>[]),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final user = ref.watch(authProvider).user;
    final userId = user?.id ?? 0;
    final apartmentsAsync = ref.watch(apartmentsProvider);
    final debtsAsync = ref.watch(debtsProvider);
    final contractsAsync = ref.watch(contractsProvider);
    final incidentsAsync = ref.watch(allIncidentsProvider);
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final quickGridCols = screenWidth >= 600 && textScale <= 1.2 ? 5 : 3;
    final quickTileHeight = (94 * textScale).clamp(92.0, 132.0);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.apartment_rounded, color: colors.primary, size: 24),
            const SizedBox(width: 8),
            const Text('AOMS'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Thông báo',
            onPressed: () => context.push('/notifications'),
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Xin chào, ${user?.hoTen.isNotEmpty == true ? user!.hoTen : 'cư dân'}!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Theo dõi căn hộ, hóa đơn và dịch vụ chung cư của bạn.',
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            // Apartment summary card
            apartmentsAsync.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 14),
                      Expanded(child: Text('Đang tải thông tin căn hộ...')),
                    ],
                  ),
                ),
              ),
              error: (error, _) => Card(
                child: ListTile(
                  leading: Icon(
                    Icons.error_outline_rounded,
                    color: colors.danger,
                  ),
                  title: const Text('Không tải được căn hộ'),
                  subtitle: Text('$error', maxLines: 2),
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(apartmentsProvider),
                    child: const Text('Thử lại'),
                  ),
                ),
              ),
              data: (apartments) {
                if (apartments.isEmpty) {
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: Icon(
                        Icons.home_work_outlined,
                        size: 36,
                        color: colors.textSecondary,
                      ),
                      title: const Text(
                        'Chưa gắn căn hộ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Liên hệ Ban quản lý để cập nhật căn hộ của bạn.',
                      ),
                      onTap: () => context.push('/apartments'),
                    ),
                  );
                }

                final primaryApt = apartments.first;
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => apartments.length == 1
                        ? context.push('/apartments/${primaryApt.id}')
                        : context.push('/apartments'),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.primarySoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.home_work_rounded,
                              size: 30,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Căn hộ ${primaryApt.maCanHo}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: colors.navy,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${primaryApt.tenToaNha} • ${formatArea(primaryApt.dienTich)}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textSecondary,
                                  ),
                                ),
                                if (apartments.length > 1) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '+${apartments.length - 1} căn hộ khác',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: colors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // Debt summary banner (unified overdue rule)
            debtsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (debts) {
                final totalDebt =
                    debts.fold<double>(0, (sum, inv) => sum + inv.tongTien);
                final totalPenalty =
                    debts.fold<double>(0, (sum, inv) => sum + inv.tienPhat);
                final overdueCount =
                    debts.where((inv) => inv.isOverdue).length;
                final dueSoonCount =
                    debts.where((inv) => inv.isDueSoon).length;
                final pendingCount =
                    debts.where((inv) => inv.isPendingApproval).length;

                final subtitle = debts.isEmpty
                    ? 'Không có hóa đơn chưa thanh toán'
                    : [
                        '${debts.length} hóa đơn',
                        if (overdueCount > 0) '$overdueCount quá hạn',
                        if (dueSoonCount > 0) '$dueSoonCount sắp đến hạn',
                        if (pendingCount > 0) '$pendingCount chờ xác nhận',
                        if (totalPenalty > 0)
                          'Phạt ${formatCurrency(totalPenalty)}',
                      ].join(' • ');

                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.go('/billing?tab=1'),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: debts.isEmpty
                            ? const [Color(0xFF0F766E), Color(0xFF16A34A)]
                            : overdueCount > 0
                                ? const [Color(0xFF991B1B), Color(0xFFDC2626)]
                                : const [AppTheme.navy, Color(0xFF2563EB)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                debts.isEmpty
                                    ? 'Tình trạng công nợ'
                                    : 'Công nợ cần thanh toán',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                debts.isEmpty
                                    ? 'Đã hoàn tất'
                                    : formatCurrency(totalDebt),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Pending PDF contract confirmation banner
            contractsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (contracts) {
                final pending = contracts
                    .where((c) => c.canUserConfirm(userId))
                    .toList();
                if (pending.isEmpty) return const SizedBox.shrink();
                final first = pending.first;
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Card(
                    color: colors.primarySoft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => pending.length == 1
                          ? context.push('/contracts/${first.id}')
                          : context.push('/contracts'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.draw_outlined,
                                color: colors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pending.length == 1
                                        ? 'Hợp đồng ${first.maHopDong} cần xác nhận'
                                        : '${pending.length} hợp đồng cần xác nhận PDF',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: colors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Kiểm tra bản PDF dự thảo căn hộ ${first.maCanHo} và xác nhận ký kết.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            // Quick Actions Grid (responsive to text/icon scale)
            const SectionHeader(title: 'Tiện ích nhanh'),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: quickGridCols,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: quickTileHeight,
              ),
              children: [
                _QuickActionTile(
                  icon: Icons.home_work_outlined,
                  label: 'Căn hộ',
                  color: colors.primary,
                  onTap: () => context.push('/apartments'),
                ),
                _QuickActionTile(
                  icon: Icons.description_outlined,
                  label: 'Hợp đồng',
                  color: const Color(0xFF0EA5E9),
                  onTap: () => context.push('/contracts'),
                ),
                _QuickActionTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Hóa đơn',
                  color: colors.info,
                  onTap: () => context.go('/billing?tab=0'),
                ),
                _QuickActionTile(
                  icon: Icons.build_outlined,
                  label: 'Báo sự cố',
                  color: colors.danger,
                  onTap: () => context.push('/incidents/create'),
                ),
                _QuickActionTile(
                  icon: Icons.sports_tennis_rounded,
                  label: 'Tiện ích',
                  color: colors.success,
                  onTap: () => context.go('/services?tab=0'),
                ),
                _QuickActionTile(
                  icon: Icons.elevator_outlined,
                  label: 'Thang máy',
                  color: colors.warning,
                  onTap: () => context.go('/services?tab=1'),
                ),
                _QuickActionTile(
                  icon: Icons.badge_outlined,
                  label: 'Khách thăm',
                  color: const Color(0xFF8B5CF6),
                  onTap: () => context.go('/services?tab=2'),
                ),
                _QuickActionTile(
                  icon: Icons.miscellaneous_services_outlined,
                  label: 'Dịch vụ',
                  color: const Color(0xFF14B8A6),
                  onTap: () => context.go('/services?tab=3'),
                ),
                _QuickActionTile(
                  icon: Icons.notifications_outlined,
                  label: 'Thông báo',
                  color: colors.navy,
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Latest Notifications
            SectionHeader(
              title: 'Thông báo mới nhất',
              actionLabel: 'Xem tất cả',
              onAction: () => context.push('/notifications'),
            ),
            const SizedBox(height: 10),
            notificationsAsync.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (_, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Không tải được thông báo.',
                    style: TextStyle(color: colors.textSecondary),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Chưa có thông báo nào từ Ban quản lý.',
                        style: TextStyle(color: colors.textSecondary),
                      ),
                    ),
                  );
                }
                final preview = items.take(3).toList();
                return Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < preview.length; i++) ...[
                        if (i > 0) const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          onTap: () => context.push('/notifications'),
                          leading: Icon(
                            preview[i].isRead
                                ? Icons.mark_email_read_outlined
                                : Icons.mark_email_unread_rounded,
                            color: preview[i].isRead
                                ? colors.textSecondary
                                : colors.primary,
                          ),
                          title: Text(
                            preview[i].tieuDe,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: preview[i].isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            formatDateTime(preview[i].taoLuc),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            // Recent Incidents
            SectionHeader(
              title: 'Sự cố gần đây',
              actionLabel: 'Tất cả',
              onAction: () => context.go('/incidents'),
            ),
            const SizedBox(height: 10),
            incidentsAsync.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (_, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Không tải được danh sách sự cố.',
                    style: TextStyle(color: colors.textSecondary),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Bạn chưa gửi yêu cầu sự cố nào.',
                        style: TextStyle(color: colors.textSecondary),
                      ),
                    ),
                  );
                }
                final preview = items.take(3).toList();
                return Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < preview.length; i++) ...[
                        if (i > 0) const Divider(indent: 16, endIndent: 16),
                        ListTile(
                          onTap: () =>
                              context.push('/incidents/${preview[i].id}'),
                          title: Text(
                            preview[i].tieuDe,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            formatDateTime(preview[i].taoLuc),
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: StatusBadge(code: preview[i].trangThai),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
