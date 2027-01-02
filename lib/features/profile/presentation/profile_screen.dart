import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/config/api_config.dart';
import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
import 'package:flutter_apt/core/theme/theme_provider.dart';
import 'package:flutter_apt/core/widgets/common_widgets.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _checkingHealth = false;

  Future<void> _checkBackendHealth() async {
    setState(() => _checkingHealth = true);
    try {
      final res = await ref.read(apiClientProvider).checkHealth();
      final db = res['duLieu']?['database'] ?? 'OK';
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Backend hoạt động bình thường (Database: $db)',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'Không kết nối được backend: $e', isError: true);
    } finally {
      if (mounted) setState(() => _checkingHealth = false);
    }
  }

  Future<void> _editServerUrl() async {
    final currentUrl = ref.read(serverUrlProvider);
    final controller = TextEditingController(text: currentUrl);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final dialogColors = dialogContext.appColors;
        return AlertDialog(
          title: const Text('Địa chỉ máy chủ Backend'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Emulator'),
                    onPressed: () =>
                        controller.text = ApiConfig.emulatorBaseUrl,
                  ),
                  ActionChip(
                    label: const Text('Render'),
                    onPressed: () =>
                        controller.text = ApiConfig.productionBaseUrl,
                  ),
                  ActionChip(
                    label: const Text('Localhost'),
                    onPressed: () =>
                        controller.text = ApiConfig.localhostBaseUrl,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'http://10.0.2.2:3000',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Lưu ý: Đổi sang máy chủ khác sẽ tự động đăng xuất phiên hiện tại để tránh gửi nhầm token sang môi trường mới.',
                style: TextStyle(
                  fontSize: 12,
                  color: dialogColors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final normalized = ApiConfig.normalizeBaseUrl(controller.text);
                final isChangingServer = normalized != currentUrl;
                if (isChangingServer) {
                  await ref.read(authProvider.notifier).logout(
                        notice:
                            'Đã đổi máy chủ sang $normalized. Vui lòng đăng nhập lại.',
                      );
                }
                await ref
                    .read(serverUrlProvider.notifier)
                    .updateUrl(normalized);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                if (!isChangingServer && mounted) {
                  showAppSnackBar(
                    context,
                    'Địa chỉ máy chủ không thay đổi: $normalized',
                    isSuccess: true,
                  );
                }
              },
              child: const Text('Lưu & Áp dụng'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc muốn đăng xuất khỏi tài khoản này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.appColors.danger,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final user = ref.watch(authProvider).user;
    final serverUrl = ref.watch(serverUrlProvider);
    final themeMode = ref.watch(themeModeProvider);
    final uiScale = ref.watch(uiScaleProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: colors.primarySoft,
                      foregroundColor: colors.primary,
                      child: Text(
                        (user?.hoTen.isNotEmpty ?? false)
                            ? user!.hoTen[0].toUpperCase()
                            : 'C',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.hoTen ?? 'Cư dân',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: colors.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user?.vaiTroLabel ?? 'Cư dân',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    InfoRow(
                      label: 'Email',
                      value: user?.email.isNotEmpty == true ? user!.email : '—',
                    ),
                    InfoRow(
                      label: 'Số điện thoại',
                      value: (user?.sdt?.isNotEmpty ?? false)
                          ? user!.sdt!
                          : 'Chưa cập nhật',
                    ),
                    InfoRow(
                      label: 'Mã tài khoản',
                      value: user != null ? '#${user.id}' : '—',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Appearance & Display Settings (Dark Mode + Font/Icon Scale)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: colors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Hiển thị & Giao diện',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: colors.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Chế độ giao diện',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          avatar: const Icon(
                            Icons.brightness_auto_rounded,
                            size: 16,
                          ),
                          label: const Text('Hệ thống'),
                          selected: themeMode == ThemeMode.system,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.system),
                        ),
                        ChoiceChip(
                          avatar: const Icon(
                            Icons.light_mode_rounded,
                            size: 16,
                          ),
                          label: const Text('Sáng'),
                          selected: themeMode == ThemeMode.light,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.light),
                        ),
                        ChoiceChip(
                          avatar: const Icon(
                            Icons.dark_mode_rounded,
                            size: 16,
                          ),
                          label: const Text('Tối'),
                          selected: themeMode == ThemeMode.dark,
                          onSelected: (_) => ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(ThemeMode.dark),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Cỡ chữ & biểu tượng',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final option in const <(double?, String)>[
                          (null, 'Theo hệ thống'),
                          (0.9, 'Nhỏ'),
                          (1.0, 'Chuẩn'),
                          (1.15, 'Lớn'),
                          (1.3, 'Rất lớn'),
                        ])
                          ChoiceChip(
                            label: Text(option.$2),
                            selected: uiScale == option.$1,
                            onSelected: (_) => ref
                                .read(uiScaleProvider.notifier)
                                .setScale(option.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.home_work_outlined,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Căn hộ & Biểu phí',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/apartments'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      Icons.description_outlined,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Hợp đồng thuê căn hộ',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/contracts'),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Hộp thư thông báo',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/notifications'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.dns_outlined,
                      color: colors.navy,
                    ),
                    title: const Text(
                      'Máy chủ Backend',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      serverUrl,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: TextButton(
                      onPressed: _editServerUrl,
                      child: const Text('Đổi'),
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: _checkingHealth
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.wifi_tethering_rounded,
                            color: colors.success,
                          ),
                    title: const Text(
                      'Kiểm tra kết nối (/health)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: _checkingHealth ? null : _checkBackendHealth,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.danger,
                  side: BorderSide(color: colors.danger),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Đăng xuất'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
