import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/incidents/domain/incident_models.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_provider.dart';

class IncidentDetailScreen extends ConsumerStatefulWidget {
  final int incidentId;

  const IncidentDetailScreen({
    super.key,
    required this.incidentId,
  });

  @override
  ConsumerState<IncidentDetailScreen> createState() =>
      _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends ConsumerState<IncidentDetailScreen> {
  int _selectedStars = 5;
  final _commentController = TextEditingController();
  bool _isSubmittingRating = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitRating() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSubmittingRating = true);
    try {
      await ref.read(incidentApiProvider).rateIncident(
            incidentId: widget.incidentId,
            diem: _selectedStars,
            nhanXet: _commentController.text.trim(),
          );
      ref.invalidate(incidentDetailProvider(widget.incidentId));
      ref.invalidate(incidentsProvider);
      ref.invalidate(allIncidentsProvider);

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Cảm ơn bạn đã đánh giá! Sự cố đã được đóng.',
        isSuccess: true,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmittingRating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final detailAsync = ref.watch(incidentDetailProvider(widget.incidentId));

    return Scaffold(
      appBar: AppBar(
        title: Text('Sự cố #${widget.incidentId}'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(incidentDetailProvider(widget.incidentId));
          await ref.read(incidentDetailProvider(widget.incidentId).future);
        },
        child: detailAsync.when(
          loading: () =>
              const LoadingView(message: 'Đang tải chi tiết sự cố...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () =>
                ref.invalidate(incidentDetailProvider(widget.incidentId)),
          ),
          data: (incident) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: colors.navy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(code: incident.trangThai),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          incident.moTa,
                          style: TextStyle(
                            fontSize: 14,
                            color: colors.textPrimary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 8),
                        if (incident.maCanHo != null)
                          InfoRow(
                            label: 'Căn hộ',
                            value:
                                '${incident.maCanHo}${incident.tenToaNha != null ? ' • ${incident.tenToaNha}' : ''}',
                          ),
                        if (incident.danhMuc != null &&
                            incident.danhMuc!.isNotEmpty)
                          InfoRow(label: 'Danh mục', value: incident.danhMuc!),
                        InfoRow(
                          label: 'Kỹ thuật phụ trách',
                          value: (incident.tenNhanVien?.isNotEmpty ?? false)
                              ? incident.tenNhanVien!
                              : 'Chưa phân công',
                        ),
                        InfoRow(
                          label: 'Thời gian gửi',
                          value: formatDateTime(incident.taoLuc),
                        ),
                        if (incident.hoanTatLuc != null)
                          InfoRow(
                            label: 'Hoàn tất lúc',
                            value: formatDateTime(incident.hoanTatLuc),
                          ),
                      ],
                    ),
                  ),
                ),
                if (incident.canRate) ...[
                  const SizedBox(height: 20),
                  _buildRatingFormCard(),
                ],
                if (incident.danhGia != null) ...[
                  const SizedBox(height: 20),
                  _buildSubmittedRatingCard(incident.danhGia!),
                ],
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Lịch sử xử lý (${incident.lichSu.length})',
                ),
                const SizedBox(height: 12),
                if (incident.lichSu.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        'Chưa có cập nhật lịch sử.',
                        style: TextStyle(color: colors.textSecondary),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          for (var i = 0; i < incident.lichSu.length; i++)
                            _TimelineTile(
                              item: incident.lichSu[i],
                              isLast: i == incident.lichSu.length - 1,
                            ),
                        ],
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

  Widget _buildRatingFormCard() {
    final colors = context.appColors;
    return Card(
      color: colors.primarySoft.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đánh giá chất lượng xử lý',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Sự cố đã hoàn tất. Đánh giá của bạn sẽ đóng yêu cầu này.',
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final star = index + 1;
                return IconButton(
                  onPressed: _isSubmittingRating
                      ? null
                      : () => setState(() => _selectedStars = star),
                  iconSize: 32,
                  icon: Icon(
                    star <= _selectedStars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: colors.warning,
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _commentController,
              enabled: !_isSubmittingRating,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                hintText: 'Nhận xét thêm (tùy chọn)...',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmittingRating ? null : _submitRating,
                child: _isSubmittingRating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text('Gửi đánh giá $_selectedStars sao'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmittedRatingCard(IncidentRatingModel rating) {
    final colors = context.appColors;
    return Card(
      color: colors.successSoft.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Đánh giá của bạn',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                      fontSize: 15,
                    ),
                  ),
                ),
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < rating.diem
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 18,
                      color: colors.warning,
                    );
                  }),
                ),
              ],
            ),
            if (rating.nhanXet != null && rating.nhanXet!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                rating.nhanXet!,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textPrimary,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Đánh giá lúc: ${formatDateTime(rating.taoLuc)}',
              style: TextStyle(
                fontSize: 11,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final IncidentHistoryModel item;
  final bool isLast;

  const _TimelineTile({
    required this.item,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: colors.border,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.hanhDongLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.nguoiDung} • ${formatDateTime(item.taoLuc)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.textSecondary,
                    ),
                  ),
                  if (item.ghiChu != null && item.ghiChu!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.ghiChu!,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
