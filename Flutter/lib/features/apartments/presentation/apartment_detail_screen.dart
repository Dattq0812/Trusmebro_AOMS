import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/billing/presentation/billing_screen.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_provider.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_screen.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';

class ApartmentDetailScreen extends ConsumerWidget {
  final int apartmentId;

  const ApartmentDetailScreen({
    super.key,
    required this.apartmentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final detailAsync = ref.watch(apartmentDetailProvider(apartmentId));

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            detailAsync.value != null
                ? 'Căn hộ ${detailAsync.value!.maCanHo}'
                : 'Hồ sơ căn hộ',
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: colors.primary,
            unselectedLabelColor: colors.textSecondary,
            indicatorColor: colors.primary,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'Tổng quan'),
              Tab(text: 'Hợp đồng'),
              Tab(text: 'Hóa đơn'),
              Tab(text: 'Sự cố'),
            ],
          ),
        ),
        body: detailAsync.when(
          loading: () =>
              const LoadingView(message: 'Đang tải thông tin căn hộ...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(apartmentDetailProvider(apartmentId)),
          ),
          data: (apt) {
            return TabBarView(
              children: [
                _OverviewTab(apartment: apt),
                _ApartmentContractsTab(apartmentId: apt.id),
                _ApartmentInvoicesTab(apartmentId: apt.id),
                _ApartmentIncidentsTab(apartmentId: apt.id),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  final ApartmentModel apartment;

  const _OverviewTab({required this.apartment});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final feesAsync = ref.watch(buildingFeesProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(apartmentDetailProvider(apartment.id));
        ref.invalidate(buildingFeesProvider);
        await ref.read(apartmentDetailProvider(apartment.id).future);
      },
      child: ListView(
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
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.apartment_rounded,
                          color: colors.primary,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Căn hộ ${apartment.maCanHo}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: colors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              apartment.tenToaNha,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (apartment.trangThaiCanHo != null &&
                                apartment.trangThaiCanHo!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              StatusBadge(code: apartment.trangThaiCanHo!),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 10),
                  InfoRow(label: 'Mã căn hộ', value: apartment.maCanHo),
                  InfoRow(label: 'Tòa nhà', value: apartment.tenToaNha),
                  if (apartment.diaChiToaNha != null &&
                      apartment.diaChiToaNha!.isNotEmpty)
                    InfoRow(label: 'Địa chỉ', value: apartment.diaChiToaNha!),
                  InfoRow(
                    label: 'Diện tích',
                    value: formatArea(apartment.dienTich),
                  ),
                  if (apartment.tang != null)
                    InfoRow(label: 'Tầng', value: 'Tầng ${apartment.tang}'),
                  if (apartment.soPhongNgu != null)
                    InfoRow(
                      label: 'Phòng ngủ',
                      value: '${apartment.soPhongNgu} phòng',
                    ),
                  if (apartment.soPhongTam != null)
                    InfoRow(
                      label: 'Phòng tắm',
                      value: '${apartment.soPhongTam} phòng',
                    ),
                  if (apartment.huong != null && apartment.huong!.isNotEmpty)
                    InfoRow(label: 'Hướng căn hộ', value: apartment.huong!),
                  if (apartment.trangThaiCanHo != null &&
                      apartment.trangThaiCanHo!.isNotEmpty)
                    InfoRow(
                      label: 'Trạng thái căn hộ',
                      value: apartment.trangThaiCanHoLabel,
                    ),
                  if (apartment.maDongHoDien != null &&
                      apartment.maDongHoDien!.isNotEmpty)
                    InfoRow(
                      label: 'Mã đồng hồ điện',
                      value: apartment.maDongHoDien!,
                    ),
                  if (apartment.maDongHoNuoc != null &&
                      apartment.maDongHoNuoc!.isNotEmpty)
                    InfoRow(
                      label: 'Mã đồng hồ nước',
                      value: apartment.maDongHoNuoc!,
                    ),
                  if (apartment.ghiChuBanGiao != null &&
                      apartment.ghiChuBanGiao!.isNotEmpty)
                    InfoRow(
                      label: 'Ghi chú bàn giao',
                      value: apartment.ghiChuBanGiao!,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Cư dân đang cư trú (${apartment.cuDan.length})',
          ),
          const SizedBox(height: 12),
          if (apartment.cuDan.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Chưa có thông tin cư dân.',
                  style: TextStyle(color: colors.textSecondary),
                ),
              ),
            )
          else
            ...apartment.cuDan.map(
              (resident) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: colors.primarySoft,
                              foregroundColor: colors.primary,
                              child: Text(
                                resident.hoTen.isNotEmpty
                                    ? resident.hoTen[0].toUpperCase()
                                    : 'C',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    resident.hoTen,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: colors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    resident.email,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(code: resident.vaiTroCuDan),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        InfoRow(
                          label: 'Số điện thoại',
                          value: (resident.sdt?.isNotEmpty ?? false)
                              ? resident.sdt!
                              : 'Chưa cập nhật',
                        ),
                        InfoRow(
                          label: 'Ngày bắt đầu',
                          value: formatDate(resident.batDau),
                        ),
                        if (resident.ketThuc != null)
                          InfoRow(
                            label: 'Ngày kết thúc',
                            value: formatDate(resident.ketThuc),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Biểu phí áp dụng cho tòa nhà'),
          const SizedBox(height: 10),
          feesAsync.when(
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Không tải được biểu phí tòa nhà.',
                  style: TextStyle(color: colors.textSecondary),
                ),
              ),
            ),
            data: (allFees) {
              final fees = allFees
                  .where((f) => f.toaNhaId == apartment.toaNhaId)
                  .toList();
              if (fees.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Chưa có khoản phí nào cho ${apartment.tenToaNha}.',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ),
                );
              }
              return Card(
                child: Column(
                  children: [
                    for (var i = 0; i < fees.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        title: Text(
                          fees[i].ten,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.navy,
                          ),
                        ),
                        subtitle: Text(
                          fees[i].cachTinhLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                        trailing: Text(
                          '${formatCurrency(fees[i].donGia)}${fees[i].unitSuffix}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colors.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ApartmentContractsTab extends ConsumerWidget {
  final int apartmentId;

  const _ApartmentContractsTab({required this.apartmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contractsAsync = ref.watch(contractsProvider);
    final userId = ref.watch(authProvider).user?.id ?? 0;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(contractsProvider);
        await ref.read(contractsProvider.future);
      },
      child: contractsAsync.when(
        loading: () =>
            const LoadingView(message: 'Đang tải hợp đồng căn hộ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(contractsProvider),
        ),
        data: (all) {
          final items =
              all.where((c) => c.canHoId == apartmentId).toList();
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.description_outlined,
                  title: 'Chưa có hợp đồng cho căn hộ này',
                  subtitle:
                      'Hợp đồng thuê (nếu có) gắn với căn hộ này sẽ xuất hiện tại đây.',
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => ContractSummaryCard(
              contract: items[index],
              currentUserId: userId,
            ),
          );
        },
      ),
    );
  }
}

class _ApartmentInvoicesTab extends ConsumerWidget {
  final int apartmentId;

  const _ApartmentInvoicesTab({required this.apartmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(allInvoicesProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(allInvoicesProvider);
        await ref.read(allInvoicesProvider.future);
      },
      child: invoicesAsync.when(
        loading: () => const LoadingView(message: 'Đang tải hóa đơn căn hộ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(allInvoicesProvider),
        ),
        data: (all) {
          final items =
              all.where((inv) => inv.canHoId == apartmentId).toList();
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  title: 'Chưa có hóa đơn cho căn hộ này',
                  subtitle:
                      'Các hóa đơn phát hành theo tháng của căn hộ sẽ xuất hiện tại đây.',
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                InvoiceSummaryCard(invoice: items[index]),
          );
        },
      ),
    );
  }
}

class _ApartmentIncidentsTab extends ConsumerWidget {
  final int apartmentId;

  const _ApartmentIncidentsTab({required this.apartmentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final incidentsAsync = ref.watch(allIncidentsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(allIncidentsProvider);
        await ref.read(allIncidentsProvider.future);
      },
      child: incidentsAsync.when(
        loading: () => const LoadingView(message: 'Đang tải sự cố căn hộ...'),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(allIncidentsProvider),
        ),
        data: (all) {
          final items =
              all.where((inc) => inc.canHoId == apartmentId).toList();

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/incidents/create?canHoId=$apartmentId'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Báo sự cố cho căn hộ này'),
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: EmptyStateView(
                    icon: Icons.build_circle_outlined,
                    title: 'Chưa có sự cố nào cho căn hộ này',
                    subtitle:
                        'Lịch sử yêu cầu bảo trì và sửa chữa của căn hộ sẽ hiển thị tại đây.',
                  ),
                )
              else
                ...items.map(
                  (incident) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        onTap: () => context.push('/incidents/${incident.id}'),
                        title: Text(
                          incident.tieuDe,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: colors.navy,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            formatDateTime(incident.taoLuc),
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                        trailing: StatusBadge(code: incident.trangThai),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
