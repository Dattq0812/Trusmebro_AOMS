import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';

class IncidentsScreen extends ConsumerWidget {
  const IncidentsScreen({super.key});

  static const _statusFilters = <(String?, String)>[
    (null, 'Tất cả'),
    ('MOI', 'Mới gửi'),
    ('DA_TIEP_NHAN', 'Đã tiếp nhận'),
    ('DANG_XU_LY', 'Đang xử lý'),
    ('DA_HOAN_TAT', 'Đã hoàn tất'),
    ('DA_DONG', 'Đã đóng'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final selectedStatus = ref.watch(incidentStatusFilterProvider);
    final incidentsAsync = ref.watch(incidentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo sự cố'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/incidents/create'),
        backgroundColor: colors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Báo sự cố'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              itemCount: _statusFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (code, label) = _statusFilters[index];
                final isSelected = selectedStatus == code;
                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) => ref
                      .read(incidentStatusFilterProvider.notifier)
                      .setStatus(code),
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(incidentsProvider);
                await ref.read(incidentsProvider.future);
              },
              child: incidentsAsync.when(
                loading: () =>
                    const LoadingView(message: 'Đang tải danh sách sự cố...'),
                error: (error, _) => ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(incidentsProvider),
                ),
                data: (incidents) {
                  if (incidents.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        EmptyStateView(
                          icon: Icons.build_circle_outlined,
                          title: 'Chưa có sự cố nào',
                          subtitle: selectedStatus == null
                              ? 'Khi căn hộ phát sinh sự cố điện, nước hay kỹ thuật, bạn có thể gửi yêu cầu tại đây.'
                              : 'Không có sự cố nào ở trạng thái này.',
                          action: selectedStatus == null
                              ? ElevatedButton.icon(
                                  onPressed: () =>
                                      context.push('/incidents/create'),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Gửi báo cáo sự cố'),
                                )
                              : null,
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
                    itemCount: incidents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _IncidentCard(incident: incidents[index]);
                    },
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

class _IncidentCard extends StatelessWidget {
  final IncidentModel incident;

  const _IncidentCard({required this.incident});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.push('/incidents/${incident.id}'),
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
                      incident.tieuDe,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(code: incident.trangThai),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                incident.moTa,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (incident.maCanHo != null)
                    _MetaChip(
                      icon: Icons.home_outlined,
                      label: incident.maCanHo!,
                    ),
                  _MetaChip(
                    icon: Icons.place_outlined,
                    label: incident.viTriLabel,
                  ),
                  if (incident.danhMuc != null && incident.danhMuc!.isNotEmpty)
                    _MetaChip(
                      icon: Icons.category_outlined,
                      label: incident.danhMuc!,
                    ),
                  if (incident.hasPhoto)
                    const _MetaChip(
                      icon: Icons.photo_outlined,
                      label: 'Có ảnh',
                    ),
                  if (incident.tenNhanVien != null &&
                      incident.tenNhanVien!.isNotEmpty)
                    _MetaChip(
                      icon: Icons.engineering_outlined,
                      label: incident.tenNhanVien!,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Gửi lúc: ${formatDateTime(incident.taoLuc)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  if (incident.trangThai == 'DA_HOAN_TAT')
                    Text(
                      'Cần đánh giá →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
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

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: colors.textSecondary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
