import 'package:material_ui/material_ui.dart';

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

StatusStyle statusStyleFor(String code) {
  return switch (code) {
    // Invoice statuses
    'CHUA_THANH_TOAN' => const StatusStyle(
        label: 'Chưa thanh toán',
        foreground: AppTheme.warning,
        background: AppTheme.warningSoft,
      ),
    'CHO_DUYET' => const StatusStyle(
        label: 'Chờ duyệt',
        foreground: AppTheme.info,
        background: AppTheme.infoSoft,
      ),
    'DA_THANH_TOAN' => const StatusStyle(
        label: 'Đã thanh toán',
        foreground: AppTheme.success,
        background: AppTheme.successSoft,
      ),
    'QUA_HAN' => const StatusStyle(
        label: 'Quá hạn',
        foreground: AppTheme.danger,
        background: AppTheme.dangerSoft,
      ),
    // Payment & service approval statuses
    'DA_DUYET' => const StatusStyle(
        label: 'Đã duyệt',
        foreground: AppTheme.success,
        background: AppTheme.successSoft,
      ),
    'TU_CHOI' => const StatusStyle(
        label: 'Từ chối',
        foreground: AppTheme.danger,
        background: AppTheme.dangerSoft,
      ),
    'THAT_BAI' => const StatusStyle(
        label: 'Thất bại',
        foreground: AppTheme.danger,
        background: AppTheme.dangerSoft,
      ),
    // Incident statuses
    'MOI' => const StatusStyle(
        label: 'Mới gửi',
        foreground: AppTheme.info,
        background: AppTheme.infoSoft,
      ),
    'DA_TIEP_NHAN' => const StatusStyle(
        label: 'Đã tiếp nhận',
        foreground: AppTheme.primary,
        background: AppTheme.primarySoft,
      ),
    'DANG_XU_LY' => const StatusStyle(
        label: 'Đang xử lý',
        foreground: AppTheme.warning,
        background: AppTheme.warningSoft,
      ),
    'DA_HOAN_TAT' => const StatusStyle(
        label: 'Đã hoàn tất',
        foreground: AppTheme.success,
        background: AppTheme.successSoft,
      ),
    'DA_DONG' => const StatusStyle(
        label: 'Đã đóng',
        foreground: AppTheme.textSecondary,
        background: Color(0xFFE2E8F0),
      ),
    // Facility booking statuses
    'DA_DAT' => const StatusStyle(
        label: 'Đã đặt',
        foreground: AppTheme.success,
        background: AppTheme.successSoft,
      ),
    'DA_HUY' => const StatusStyle(
        label: 'Đã hủy',
        foreground: AppTheme.textSecondary,
        background: Color(0xFFE2E8F0),
      ),
    // Resident roles
    'CHU_SO_HUU' => const StatusStyle(
        label: 'Chủ sở hữu',
        foreground: AppTheme.primary,
        background: AppTheme.primarySoft,
      ),
    'NGUOI_THUE' => const StatusStyle(
        label: 'Người thuê',
        foreground: AppTheme.info,
        background: AppTheme.infoSoft,
      ),
    // Notification scopes
    'TOAN_KHU' => const StatusStyle(
        label: 'Toàn khu',
        foreground: AppTheme.primary,
        background: AppTheme.primarySoft,
      ),
    'TOA_NHA' => const StatusStyle(
        label: 'Tòa nhà',
        foreground: AppTheme.info,
        background: AppTheme.infoSoft,
      ),
    'CAN_HO' => const StatusStyle(
        label: 'Căn hộ',
        foreground: AppTheme.warning,
        background: AppTheme.warningSoft,
      ),
    _ => StatusStyle(
        label: code,
        foreground: AppTheme.textSecondary,
        background: const Color(0xFFE2E8F0),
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
    final style = statusStyleFor(code);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        customLabel ?? style.label,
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
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.navy,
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
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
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
                  const TextStyle(
                    color: AppTheme.textPrimary,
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
                style: const TextStyle(color: AppTheme.textSecondary),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: AppTheme.danger,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Không thể tải dữ liệu',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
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
  final bg = isError
      ? AppTheme.danger
      : isSuccess
          ? AppTheme.success
          : AppTheme.navy;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: bg,
      ),
    );
}
