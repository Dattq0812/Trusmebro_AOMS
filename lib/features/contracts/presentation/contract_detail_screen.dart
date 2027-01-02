import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import 'package:flutter_apt/core/network/api_exception.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/utils/formatters.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/billing/presentation/billing_provider.dart';
import 'package:flutter_apt/features/billing/presentation/billing_screen.dart';
import 'package:flutter_apt/features/contracts/domain/contract_model.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_provider.dart';

class ContractDetailScreen extends ConsumerStatefulWidget {
  final int contractId;

  const ContractDetailScreen({
    super.key,
    required this.contractId,
  });

  @override
  ConsumerState<ContractDetailScreen> createState() =>
      _ContractDetailScreenState();
}

class _ContractDetailScreenState extends ConsumerState<ContractDetailScreen> {
  bool _isConfirming = false;
  bool _isDownloadingPdf = false;
  String? _downloadedPdfPath;

  Future<String?> _ensurePdfDownloaded(ContractModel contract) async {
    if (_downloadedPdfPath != null) return _downloadedPdfPath;
    setState(() => _isDownloadingPdf = true);
    try {
      final result = await ref.read(contractApiProvider).downloadContractPdf(
            contract.id,
            fileName: contract.maHopDong,
          );
      if (!mounted) return null;
      setState(() => _downloadedPdfPath = result.filePath);
      if (!result.validPdfHeader) {
        showAppSnackBar(
          context,
          'Cảnh báo: Tệp tải về không có chữ ký tiêu đề PDF chuẩn.',
          isError: true,
        );
      }
      return result.filePath;
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.displayMessage, isError: true);
      return null;
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), isError: true);
      return null;
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _openPdf(ContractModel contract) async {
    final path = await _ensurePdfDownloaded(contract);
    if (path == null || !mounted) return;
    try {
      final result = await OpenFilex.open(path);
      if (!mounted) return;
      if (result.type == ResultType.noAppToOpen) {
        showAppSnackBar(
          context,
          'Thiết bị chưa có ứng dụng đọc PDF. Hãy dùng nút Chia sẻ PDF để lưu hoặc gửi sang ứng dụng khác.',
          isError: true,
        );
      } else if (result.type != ResultType.done) {
        showAppSnackBar(
          context,
          'Không mở được tệp PDF (${result.message}). Bạn có thể dùng nút Chia sẻ PDF.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Không mở được tệp PDF trực tiếp: $e',
        isError: true,
      );
    }
  }

  Future<void> _sharePdf(ContractModel contract) async {
    final path = await _ensurePdfDownloaded(contract);
    if (path == null || !mounted) return;
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: 'application/pdf')],
          subject: 'Hợp đồng thuê ${contract.maHopDong}',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'Không thể chia sẻ tệp PDF: $e', isError: true);
    }
  }

  Future<void> _confirmContract(ContractModel contract, int userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận hợp đồng thuê'),
        content: Text(
          'Bạn xác nhận đã đọc và đồng ý với bản PDF hợp đồng ${contract.maHopDong} '
          'với vai trò ${contract.userPartyLabel(userId)}?\n\n'
          'Sau khi một bên xác nhận, bản nháp và tệp PDF sẽ được khóa để Ban quản lý hoàn tất ký.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Đồng ý xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isConfirming = true);
    try {
      await ref.read(contractApiProvider).confirmContract(contract.id);
      ref.invalidate(contractDetailProvider(contract.id));
      ref.invalidate(contractsProvider);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Đã ghi nhận xác nhận hợp đồng thành công.',
        isSuccess: true,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.displayMessage, isError: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isConfirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final userId = ref.watch(authProvider).user?.id ?? 0;
    final detailAsync = ref.watch(contractDetailProvider(widget.contractId));
    final invoicesAsync = ref.watch(allInvoicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          detailAsync.value?.maHopDong ?? 'Hợp đồng #${widget.contractId}',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(contractDetailProvider(widget.contractId));
          ref.invalidate(allInvoicesProvider);
          await ref.read(contractDetailProvider(widget.contractId).future);
        },
        child: detailAsync.when(
          loading: () =>
              const LoadingView(message: 'Đang tải chi tiết hợp đồng...'),
          error: (error, _) => ErrorStateView(
            error: error,
            onRetry: () =>
                ref.invalidate(contractDetailProvider(widget.contractId)),
          ),
          data: (contract) {
            final relatedInvoices = (invoicesAsync.value ?? [])
                .where((inv) => inv.hopDongId == contract.id)
                .toList();
            final canConfirm = contract.canUserConfirm(userId);
            final daysLeft = contract.daysUntilExpiryAt(DateTime.now());

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                if (contract.isExpiringSoon && daysLeft != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.warningSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_rounded, color: colors.warning),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            daysLeft == 0
                                ? 'Hợp đồng hết hạn vào hôm nay. Vui lòng liên hệ Ban quản lý để gia hạn.'
                                : 'Hợp đồng sắp hết hạn trong $daysLeft ngày (${formatDate(contract.ngayKetThuc)}).',
                            style: TextStyle(
                              color: colors.warning,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                contract.maHopDong,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: colors.navy,
                                ),
                              ),
                            ),
                            StatusBadge(code: contract.trangThai),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        InfoRow(
                          label: 'Căn hộ',
                          value: '${contract.maCanHo} • ${contract.tenToaNha}',
                        ),
                        InfoRow(
                          label: 'Tiền thuê / tháng',
                          value: formatCurrency(contract.tienThue),
                          valueStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                          ),
                        ),
                        if (contract.tienDatCoc > 0)
                          InfoRow(
                            label: 'Tiền đặt cọc',
                            value: formatCurrency(contract.tienDatCoc),
                          ),
                        InfoRow(
                          label: 'Ngày bắt đầu',
                          value: formatDate(contract.ngayBatDau),
                        ),
                        InfoRow(
                          label: 'Ngày kết thúc',
                          value: contract.ngayKetThuc != null
                              ? formatDate(contract.ngayKetThuc)
                              : 'Không thời hạn',
                        ),
                        InfoRow(
                          label: 'Chu kỳ hóa đơn',
                          value:
                              'Phát hành ngày ${contract.ngayPhatHanh} • Hạn nộp ngày ${contract.ngayDenHan}',
                        ),
                        if (contract.kyLuc != null)
                          InfoRow(
                            label: 'Thời điểm ký',
                            value: formatDateTime(contract.kyLuc),
                          ),
                        if (contract.chamDutLuc != null)
                          InfoRow(
                            label: 'Chấm dứt lúc',
                            value: formatDateTime(contract.chamDutLuc),
                          ),
                        if (contract.lyDoChamDut != null &&
                            contract.lyDoChamDut!.isNotEmpty)
                          InfoRow(
                            label: 'Lý do chấm dứt',
                            value: contract.lyDoChamDut!,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Parties info card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Các bên hợp đồng',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.navy,
                          ),
                        ),
                        const SizedBox(height: 10),
                        InfoRow(
                          label: 'Chủ sở hữu',
                          value: contract.tenBenChoThue ??
                              contract.tenChuSoHuu ??
                              'Chưa cập nhật',
                        ),
                        if (contract.sdtBenChoThue != null &&
                            contract.sdtBenChoThue!.isNotEmpty)
                          InfoRow(
                            label: 'SĐT bên cho thuê',
                            value: contract.sdtBenChoThue!,
                          ),
                        if (contract.emailBenChoThue != null &&
                            contract.emailBenChoThue!.isNotEmpty)
                          InfoRow(
                            label: 'Email bên cho thuê',
                            value: contract.emailBenChoThue!,
                          ),
                        if (contract.diaChiBenChoThue != null &&
                            contract.diaChiBenChoThue!.isNotEmpty)
                          InfoRow(
                            label: 'Địa chỉ liên hệ',
                            value: contract.diaChiBenChoThue!,
                          ),
                        const Divider(height: 18),
                        InfoRow(
                          label: 'Người thuê',
                          value: contract.tenNguoiThue,
                        ),
                        if (contract.emailNguoiThue != null &&
                            contract.emailNguoiThue!.isNotEmpty)
                          InfoRow(
                            label: 'Email người thuê',
                            value: contract.emailNguoiThue!,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // PDF & 2-party confirmation workflow card
                Card(
                  color: canConfirm
                      ? colors.primarySoft.withValues(alpha: 0.55)
                      : colors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.picture_as_pdf_outlined,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tài liệu PDF & Xác nhận hai bên',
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
                        if (!contract.hasPdf)
                          Text(
                            'Ban quản lý chưa đính kèm tệp PDF hợp đồng.',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.textSecondary,
                            ),
                          )
                        else ...[
                          InfoRow(
                            label: 'Dung lượng PDF',
                            value: contract.formattedPdfSize,
                          ),
                          if (contract.pdfTaiLenLuc != null)
                            InfoRow(
                              label: 'Tải lên lúc',
                              value: formatDateTime(contract.pdfTaiLenLuc),
                            ),
                          if (contract.pdfSha256 != null)
                            InfoRow(
                              label: 'SHA-256',
                              value:
                                  '${contract.pdfSha256!.substring(0, contract.pdfSha256!.length > 16 ? 16 : contract.pdfSha256!.length)}...',
                            ),
                          const Divider(height: 18),
                          _ConfirmationRow(
                            label: 'Chủ sở hữu xác nhận',
                            confirmedAt: contract.chuSoHuuXacNhanLuc,
                          ),
                          const SizedBox(height: 6),
                          _ConfirmationRow(
                            label: 'Người thuê xác nhận',
                            confirmedAt: contract.nguoiThueXacNhanLuc,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _isDownloadingPdf
                                    ? null
                                    : () => _openPdf(contract),
                                icon: _isDownloadingPdf
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.open_in_new_rounded),
                                label: const Text('Mở xem PDF'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isDownloadingPdf
                                    ? null
                                    : () => _sharePdf(contract),
                                icon: const Icon(Icons.share_outlined),
                                label: const Text('Chia sẻ / Lưu PDF'),
                              ),
                            ],
                          ),
                          if (_downloadedPdfPath != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Đã tải bản tạm tại: $_downloadedPdfPath',
                              style: TextStyle(
                                fontSize: 11,
                                color: colors.success,
                              ),
                            ),
                          ],
                          if (canConfirm) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Vui lòng mở và kiểm tra kỹ nội dung bản PDF trước khi xác nhận.',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isConfirming
                                    ? null
                                    : () => _confirmContract(contract, userId),
                                icon: _isConfirming
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline),
                                label: const Text('Xác nhận đồng ý bản PDF'),
                              ),
                            ),
                          ] else if (contract.isDraft &&
                              contract.hasUserConfirmed(userId)) ...[
                            const SizedBox(height: 10),
                            Text(
                              contract.pdfDaXacNhan
                                  ? 'Cả hai bên đã xác nhận. Đang chờ Ban quản lý ký chính thức.'
                                  : 'Bạn đã xác nhận. Đang chờ bên còn lại xác nhận bản PDF.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.success,
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),

                if (contract.dieuKhoan != null &&
                    contract.dieuKhoan!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'Điều khoản hợp đồng'),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        contract.dieuKhoan!,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.textPrimary,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ),
                ],

                if (relatedInvoices.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Hóa đơn phát hành theo hợp đồng (${relatedInvoices.length})',
                  ),
                  const SizedBox(height: 10),
                  ...relatedInvoices.map(
                    (inv) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InvoiceSummaryCard(invoice: inv),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ConfirmationRow extends StatelessWidget {
  final String label;
  final DateTime? confirmedAt;

  const _ConfirmationRow({
    required this.label,
    required this.confirmedAt,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final confirmed = confirmedAt != null;
    return Row(
      children: [
        Icon(
          confirmed
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 18,
          color: confirmed ? colors.success : colors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          confirmed ? formatDateTime(confirmedAt) : 'Chờ xác nhận',
          style: TextStyle(
            fontSize: 12,
            color: confirmed ? colors.success : colors.warning,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
