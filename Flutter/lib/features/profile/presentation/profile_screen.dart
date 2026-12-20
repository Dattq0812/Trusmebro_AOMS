import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/core/config/api_config.dart';
import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/core/theme/app_theme.dart';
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
    final controller = TextEditingController(text: ref.read(serverUrlProvider));
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                await ref
                    .read(serverUrlProvider.notifier)
                    .updateUrl(controller.text);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                if (mounted) {
                  showAppSnackBar(
                    context,
                    'Đã cập nhật URL: ${ref.read(serverUrlProvider)}',
                    isSuccess: true,
                  );
                }
              },
              child: const Text('Lưu'),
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
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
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
    final user = ref.watch(authProvider).user;
    final serverUrl = ref.watch(serverUrlProvider);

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
                      backgroundColor: AppTheme.primarySoft,
                      foregroundColor: AppTheme.primary,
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
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user?.vaiTroLabel ?? 'Cư dân',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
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
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.home_work_outlined,
                      color: AppTheme.primary,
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
                    leading: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppTheme.primary,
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
                    leading: const Icon(
                      Icons.dns_outlined,
                      color: AppTheme.navy,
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
                        : const Icon(
                            Icons.wifi_tethering_rounded,
                            color: AppTheme.success,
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
                  foregroundColor: AppTheme.danger,
                  side: const BorderSide(color: AppTheme.danger),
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
