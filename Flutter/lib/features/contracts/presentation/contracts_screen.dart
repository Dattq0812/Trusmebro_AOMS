import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_provider.dart';

class ContractsScreen extends ConsumerStatefulWidget {
  const ContractsScreen({super.key});

  @override
  ConsumerState<ContractsScreen> createState() => _ContractsScreenState();
}

class _ContractsScreenState extends ConsumerState<ContractsScreen> {
  String? _statusFilter;

  static const _filters = <(String?, String)>[
    (null, 'Tất cả'),
    ('DA_KY', 'Đã ký'),
    ('NHAP', 'Bản nháp'),
    ('DA_CHAM_DUT', 'Đã chấm dứt'),
  ];

  @override
  Widget build(BuildContext context) {
    final contractsAsync = ref.watch(contractsProvider);
    final userId = ref.watch(authProvider).user?.id ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hợp đồng thuê căn hộ'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (code, label) = _filters[index];
                return ChoiceChip(
                  label: Text(label),
                  selected: _statusFilter == code,
                  onSelected: (_) => setState(() => _statusFilter = code),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(contractsProvider);
                await ref.read(contractsProvider.future);
              },
              child: contractsAsync.when(
                loading: () =>
                    const LoadingView(message: 'Đang tải danh sách hợp đồng...'),
                error: (error, _) => ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(contractsProvider),
                ),
                data: (all) {
                  final items = _statusFilter == null
                      ? all
                      : all.where((c) => c.trangThai == _statusFilter).toList();
                  if (items.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        EmptyStateView(
                          icon: Icons.description_outlined,
                          title: 'Chưa có hợp đồng nào',
                          subtitle: _statusFilter == null
                              ? 'Các hợp đồng thuê căn hộ liên quan đến tài khoản của bạn (chủ sở hữu hoặc người thuê) sẽ hiển thị tại đây.'
                              : 'Không có hợp đồng ở trạng thái đang lọc.',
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
            ),
          ),
        ],
      ),
    );
  }
}

class ContractSummaryCard extends StatelessWidget {
  final ContractModel contract;
  final int currentUserId;

  const ContractSummaryCard({
    super.key,
    required this.contract,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final needsConfirm = contract.canUserConfirm(currentUserId);
    final daysLeft = contract.daysUntilExpiryAt(DateTime.now());

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/contracts/${contract.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contract.maHopDong,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: colors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Căn hộ ${contract.maCanHo} • ${contract.tenToaNha}',
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(code: contract.trangThai),
                ],
              ),
              if (needsConfirm || contract.isExpiringSoon) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (needsConfirm)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.draw_outlined,
                              size: 15,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Cần bạn xác nhận PDF',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (contract.isExpiringSoon && daysLeft != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.warningSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          daysLeft == 0
                              ? 'Hết hạn hôm nay'
                              : 'Sắp hết hạn (còn $daysLeft ngày)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.warning,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              InfoRow(
                label: 'Tiền thuê hàng tháng',
                value: formatCurrency(contract.tienThue),
                valueStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
              InfoRow(
                label: 'Hiệu lực',
                value:
                    '${formatDate(contract.ngayBatDau)} → ${contract.ngayKetThuc != null ? formatDate(contract.ngayKetThuc) : 'Không thời hạn'}',
              ),
              InfoRow(
                label: 'Vai trò của bạn',
                value: contract.userPartyLabel(currentUserId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
