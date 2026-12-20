import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_apt/core/network/providers.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/notifications/data/notification_api.dart';
import 'package:flutter_apt/features/notifications/domain/notification_model.dart';

final notificationApiProvider = Provider<NotificationApi>((ref) {
  return NotificationApi(ref.watch(apiClientProvider));
});

final notificationsProvider =
    FutureProvider<List<NotificationModel>>((ref) async {
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId == null) return [];
  return ref.watch(notificationApiProvider).getNotifications();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).value ?? [];
  return items.where((item) => !item.isRead).length;
});
