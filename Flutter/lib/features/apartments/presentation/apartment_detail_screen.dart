import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_provider.dart';

class ApartmentDetailScreen extends ConsumerWidget {
  final int apartmentId;

  const ApartmentDetailScreen({
    super.key,
    required this.apartmentId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(apartmentDetailProvider(apartmentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết căn hộ'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(apartmentDetailProvider(apartmentId));
          await ref.read(apartmentDetailProvider(apartmentId).future);
        },
        child: detailAsync.when(
          loading: () => const LoadingView(message: 'Đang tải thông tin căn hộ...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(apartmentDetailProvider(apartmentId)),
          ),
          data: (apt) {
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
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.primarySoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.apartment_rounded,
                                color: AppTheme.primary,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Căn hộ ${apt.maCanHo}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    apt.tenToaNha,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 10),
                        InfoRow(label: 'Mã căn hộ', value: apt.maCanHo),
                        InfoRow(label: 'Tòa nhà', value: apt.tenToaNha),
                        if (apt.diaChiToaNha != null &&
                            apt.diaChiToaNha!.isNotEmpty)
                          InfoRow(label: 'Địa chỉ', value: apt.diaChiToaNha!),
                        InfoRow(
                          label: 'Diện tích',
                          value: formatArea(apt.dienTich),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Cư dân đang cư trú (${apt.cuDan.length})',
                ),
                const SizedBox(height: 12),
                if (apt.cuDan.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Chưa có thông tin cư dân.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ),
                  )
                else
                  ...apt.cuDan.map(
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
                                    backgroundColor: AppTheme.primarySoft,
                                    foregroundColor: AppTheme.primary,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          resident.hoTen,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: AppTheme.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          resident.email,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
              ],
            );
          },
        ),
      ),
    );
  }
}
