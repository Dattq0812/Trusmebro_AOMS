import 'package:flutter/material.dart';

import 'package:flutter_apt/core/theme/app_theme.dart';

class StatusStyle {
  final String label;
  final Color foreground;
  final Color background;

  const StatusStyle({
    required this.label,
    required this.foreground,
    required this.background,
  });
}

StatusStyle statusStyleFor(String code, {AppColors colors = AppColors.light}) {
  return switch (code) {
    // Invoice statuses
    'CHUA_THANH_TOAN' => StatusStyle(
        label: 'Chưa thanh toán',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    'CHO_DUYET' => StatusStyle(
        label: 'Chờ duyệt',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'CHO_XAC_NHAN' => StatusStyle(
        label: 'Chờ xác nhận',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'DA_THANH_TOAN' => StatusStyle(
        label: 'Đã thanh toán',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'QUA_HAN' => StatusStyle(
        label: 'Quá hạn',
        foreground: colors.danger,
        background: colors.dangerSoft,
      ),
    'SAP_DEN_HAN' => StatusStyle(
        label: 'Sắp đến hạn',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    // Payment & service approval statuses
    'DA_DUYET' => StatusStyle(
        label: 'Đã duyệt',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'TU_CHOI' => StatusStyle(
        label: 'Từ chối',
        foreground: colors.danger,
        background: colors.dangerSoft,
      ),
    'THAT_BAI' => StatusStyle(
        label: 'Thất bại',
        foreground: colors.danger,
        background: colors.dangerSoft,
      ),
    // Incident statuses
    'MOI' => StatusStyle(
        label: 'Mới gửi',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'DA_TIEP_NHAN' => StatusStyle(
        label: 'Đã tiếp nhận',
        foreground: colors.primary,
        background: colors.primarySoft,
      ),
    'DANG_XU_LY' => StatusStyle(
        label: 'Đang xử lý',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    'DA_HOAN_TAT' => StatusStyle(
        label: 'Đã hoàn tất',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'DA_DONG' => StatusStyle(
        label: 'Đã đóng',
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
    // Facility booking statuses
    'DA_DAT' => StatusStyle(
        label: 'Đã đặt',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'DA_HUY' => StatusStyle(
        label: 'Đã hủy',
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
    // Visitor check-in/out statuses
    'DA_DANG_KY' => StatusStyle(
        label: 'Đã đăng ký',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'DA_VAO' => StatusStyle(
        label: 'Đã vào',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'DA_RA' => StatusStyle(
        label: 'Đã ra',
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
    // Resident roles
    'CHU_SO_HUU' => StatusStyle(
        label: 'Chủ sở hữu',
        foreground: colors.primary,
        background: colors.primarySoft,
      ),
    'NGUOI_THUE' => StatusStyle(
        label: 'Người thuê',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    // Notification scopes
    'TOAN_KHU' => StatusStyle(
        label: 'Toàn khu',
        foreground: colors.primary,
        background: colors.primarySoft,
      ),
    'TOA_NHA' => StatusStyle(
        label: 'Tòa nhà',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'CAN_HO' => StatusStyle(
        label: 'Căn hộ',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    // Apartment statuses (Phase 7)
    'DANG_SU_DUNG' => StatusStyle(
        label: 'Đang sử dụng',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'TRONG' => StatusStyle(
        label: 'Đang trống',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'BAO_TRI' => StatusStyle(
        label: 'Đang bảo trì',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    // Contract statuses (Phase 7)
    'NHAP' => StatusStyle(
        label: 'Bản nháp',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    'DA_KY' => StatusStyle(
        label: 'Đã ký',
        foreground: colors.success,
        background: colors.successSoft,
      ),
    'DA_CHAM_DUT' => StatusStyle(
        label: 'Đã chấm dứt',
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
    // Overdue warning tiers (Migration 008)
    'NHAC_QUA_HAN' => StatusStyle(
        label: 'Nhắc quá hạn',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    'CANH_BAO_1' => StatusStyle(
        label: 'Cảnh báo mức 1',
        foreground: colors.warning,
        background: colors.warningSoft,
      ),
    'CANH_BAO_2' => StatusStyle(
        label: 'Cảnh báo mức 2',
        foreground: colors.danger,
        background: colors.dangerSoft,
      ),
    'CANH_BAO_CUOI' => StatusStyle(
        label: 'Cảnh báo cuối',
        foreground: colors.danger,
        background: colors.dangerSoft,
      ),
    // Invoice sources
    'TU_DONG' => StatusStyle(
        label: 'Tự động (Hợp đồng)',
        foreground: colors.info,
        background: colors.infoSoft,
      ),
    'THU_CONG' => StatusStyle(
        label: 'Phát hành thủ công',
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
    _ => StatusStyle(
        label: code,
        foreground: colors.textSecondary,
        background: colors.neutralSoft,
      ),
  };
}

class StatusBadge extends StatelessWidget {
  final String code;
  final String? customLabel;

  const StatusBadge({
    super.key,
    required this.code,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final style = statusStyleFor(code, colors: context.appColors);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        customLabel ?? style.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: style.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.navy,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: valueStyle ??
                  TextStyle(
                    color: colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  final String? message;

  const LoadingView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: colors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.navy,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const ErrorStateView({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: colors.danger,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Không thể tải dữ liệu',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  bool isSuccess = false,
}) {
  final colors = context.appColors;
  final bg = isError
      ? const Color(0xFFDC2626)
      : isSuccess
          ? const Color(0xFF16A34A)
          : colors.surface == AppColors.dark.surface
              ? const Color(0xFF334155)
              : AppColors.light.navy;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: bg,
      ),
    );
}
