import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/models/notification_item.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(apiClient: ref.read(apiClientProvider));
});

final notificationsProvider = FutureProvider<List<NotificationItem>>((ref) {
  return ref.read(notificationRepositoryProvider).getNotifications();
});

class NotificationRepository {
  const NotificationRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<NotificationItem>> getNotifications() async {
    final response = await apiClient.get<dynamic>('/notifications/');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected a notifications array.');
    }
    return data
        .map(
          (item) =>
              NotificationItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<void> markRead(String notificationId) async {
    await apiClient.post<void>('/notifications/$notificationId/read/');
  }

  Future<void> markAllRead() async {
    await apiClient.post<void>('/notifications/mark-all-read/');
  }
}
