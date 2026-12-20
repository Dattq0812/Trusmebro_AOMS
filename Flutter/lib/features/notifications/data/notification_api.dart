import 'package:flutter_apt/core/network/api_client.dart';
import 'package:flutter_apt/features/notifications/domain/notification_model.dart';

class NotificationApi {
  final ApiClient _client;

  const NotificationApi(this._client);

  Future<List<NotificationModel>> getNotifications() async {
    final json = await _client.getJson('/api/thong-bao');
    final data = json['duLieu'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList();
  }

  Future<void> markAsRead(int notificationId) async {
    await _client.patchJson('/api/thong-bao/$notificationId/da-doc');
  }
}
