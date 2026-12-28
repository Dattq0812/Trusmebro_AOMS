import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/domain/apartment_model.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';

class ApartmentsScreen extends ConsumerWidget {
  const ApartmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final apartmentsAsync = ref.watch(apartmentsProvider);
    final feesAsync = ref.watch(buildingFeesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Căn hộ của tôi'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(apartmentsProvider);
          ref.invalidate(buildingFeesProvider);
          await Future.wait([
            ref.read(apartmentsProvider.future),
            ref.read(buildingFeesProvider.future),
          ]);
        },
        child: apartmentsAsync.when(
          loading: () =>
              const LoadingView(message: 'Đang tải danh sách căn hộ...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(apartmentsProvider),
          ),
          data: (apartments) {
            if (apartments.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 80),
                  EmptyStateView(
                    icon: Icons.home_work_outlined,
                    title: 'Chưa có căn hộ nào được gắn',
                    subtitle:
                        'Vui lòng liên hệ Ban quản lý để gắn thông tin căn hộ cho tài khoản của bạn.',
                  ),
                ],
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                const SectionHeader(title: 'Danh sách căn hộ đang cư trú'),
                const SizedBox(height: 12),
                ...apartments.map(
                  (apt) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ApartmentCard(apartment: apt),
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader(title: 'Biểu phí tòa nhà'),
                const SizedBox(height: 12),
                feesAsync.when(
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
                        'Không tải được biểu phí: $error',
                        style: TextStyle(color: colors.danger),
                      ),
                    ),
                  ),
                  data: (fees) {
                    if (fees.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Chưa có biểu phí nào được cấu hình cho tòa nhà.',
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
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.payments_outlined,
                                  color: colors.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                fees[i].ten,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: colors.navy,
                                ),
                              ),
                              subtitle: Text(
                                '${fees[i].tenToaNha} • ${fees[i].cachTinhLabel}',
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
            );
          },
        ),
      ),
    );
  }
}

class _ApartmentCard extends StatelessWidget {
  final ApartmentModel apartment;

  const _ApartmentCard({required this.apartment});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/apartments/${apartment.id}'),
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
                  color: colors.primary,
                  size: 28,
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      apartment.tenToaNha,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.textPrimary,
                      ),
                    ),
                    if (apartment.diaChiToaNha != null &&
                        apartment.diaChiToaNha!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        apartment.diaChiToaNha!,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Diện tích: ${formatArea(apartment.dienTich)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (apartment.tang != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.background,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Tầng ${apartment.tang}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        if (apartment.trangThaiCanHo != null &&
                            apartment.trangThaiCanHo!.isNotEmpty)
                          StatusBadge(code: apartment.trangThaiCanHo!),
                      ],
                    ),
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
  }
}
