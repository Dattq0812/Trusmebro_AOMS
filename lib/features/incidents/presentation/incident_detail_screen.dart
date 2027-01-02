import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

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
  final _imagePicker = ImagePicker();
  bool _isSubmittingRating = false;
  bool _isUploadingPhoto = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > maxIncidentPhotoBytes) {
        showAppSnackBar(
          context,
          'Ảnh vượt quá dung lượng tối đa 5 MB.',
          isError: true,
        );
        return;
      }
      final mime = detectSupportedImageMime(bytes);
      if (mime == null) {
        showAppSnackBar(
          context,
          'Chỉ hỗ trợ ảnh định dạng JPEG, PNG hoặc WebP.',
          isError: true,
        );
        return;
      }

      setState(() => _isUploadingPhoto = true);
      await ref.read(incidentApiProvider).uploadIncidentPhoto(
            incidentId: widget.incidentId,
            bytes: bytes,
            contentType: mime,
          );
      ref.invalidate(incidentDetailProvider(widget.incidentId));
      ref.invalidate(incidentPhotoProvider(widget.incidentId));
      ref.invalidate(incidentsProvider);
      ref.invalidate(allIncidentsProvider);

      if (!mounted) return;
      showAppSnackBar(
        context,
        'Đã tải ảnh sự cố thành công.',
        isSuccess: true,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _openPhotoFullscreen(Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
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
          ref.invalidate(incidentPhotoProvider(widget.incidentId));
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
                        InfoRow(
                          label: 'Vị trí',
                          value: incident.viTriLabel,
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
                if (incident.hasPhoto || incident.canUploadPhoto) ...[
                  const SizedBox(height: 18),
                  _buildPhotoCard(incident),
                ],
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

  Widget _buildPhotoCard(IncidentModel incident) {
    final colors = context.appColors;
    final photoAsync =
        incident.hasPhoto ? ref.watch(incidentPhotoProvider(incident.id)) : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.photo_camera_outlined, color: colors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ảnh hiện trường',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (photoAsync != null)
              photoAsync.when(
                loading: () => const SizedBox(
                  height: 140,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Không tải được ảnh sự cố: $error',
                      style: TextStyle(fontSize: 13, color: colors.danger),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () =>
                          ref.invalidate(incidentPhotoProvider(incident.id)),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Thử tải lại ảnh'),
                    ),
                  ],
                ),
                data: (bytes) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _openPhotoFullscreen(bytes),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          bytes,
                          width: double.infinity,
                          height: 220,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Chạm vào ảnh để phóng to.',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'Sự cố chưa có ảnh đính kèm. Bạn có thể bổ sung ảnh trong khi trạng thái còn là Mới gửi.',
                style: TextStyle(fontSize: 13, color: colors.textSecondary),
              ),
            if (incident.canUploadPhoto) ...[
              const SizedBox(height: 12),
              if (_isUploadingPhoto)
                const Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text('Đang tải ảnh lên...'),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickAndUploadPhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(
                        incident.hasPhoto ? 'Chụp ảnh mới' : 'Chụp ảnh',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickAndUploadPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(
                        incident.hasPhoto ? 'Thay ảnh từ thư viện' : 'Chọn ảnh',
                      ),
                    ),
                  ],
                ),
            ],
          ],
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
