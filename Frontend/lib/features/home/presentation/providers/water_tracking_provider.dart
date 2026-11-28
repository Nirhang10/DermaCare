import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/services/notification_service.dart';
import '../../domain/models/water_tracking.dart';

part 'water_tracking_provider.g.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

@Riverpod(keepAlive: true)
class WaterTrackingNotifier extends _$WaterTrackingNotifier {
  late ApiClient _api;
  late NotificationService _notificationService;
  Future<void> _operationQueue = Future<void>.value();
  bool _remindersEnabled = false;

  @override
  Future<WaterTracking> build() async {
    _api = ref.read(apiClientProvider);
    _notificationService = ref.read(notificationServiceProvider);
    await _notificationService.initialize();
    final tracking = await _fetchTracking();
    final reminderResponse = await _api.get<Map<String, dynamic>>(
      '/routines/reminders/',
    );
    _remindersEnabled =
        reminderResponse.data?['water_reminders_enabled'] as bool? ?? false;
    if (_remindersEnabled) {
      await _notificationService.scheduleWaterReminders();
    }
    return tracking;
  }

  Future<void> addGlass() async {
    final updated = await _runSerialized<WaterTracking?>(() async {
      final current = await future;
      if (current.glassesCompleted >= current.dailyGoal) return null;

      await _api.post<Map<String, dynamic>>(
        '/hydration/log/',
        data: const {'glasses': 1},
      );
      final updated = await _fetchTracking();
      state = AsyncData(updated);
      return updated;
    });
    if (updated == null) return;

    if (!remindersEnabled) return;

    await _notificationService.showGlassCompletedNotification(
      updated.glassesCompleted,
    );

    // Special notification when goal reached
    if (updated.goalReached) {
      await _notificationService.showGoalReachedNotification(updated.dailyGoal);
    }
  }

  Future<T> _runSerialized<T>(Future<T> Function() operation) {
    final result = _operationQueue.then((_) => operation());
    _operationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<WaterTracking> _fetchTracking() async {
    final response = await _api.get<Map<String, dynamic>>('/hydration/today/');
    final data = response.data;
    if (data == null) {
      throw StateError('The server returned no hydration data.');
    }
    return WaterTracking.fromJson(data);
  }

  Future<void> enableReminders() async {
    await _notificationService.scheduleWaterReminders();
    try {
      await _api.put<Map<String, dynamic>>(
        '/routines/reminders/',
        data: const {'water_reminders_enabled': true},
      );
      _remindersEnabled = true;
    } catch (_) {
      await _notificationService.cancelAllReminders();
      rethrow;
    }
  }

  Future<void> disableReminders() async {
    await _api.put<Map<String, dynamic>>(
      '/routines/reminders/',
      data: const {'water_reminders_enabled': false},
    );
    _remindersEnabled = false;
    await _notificationService.cancelAllReminders();
  }

  bool get remindersEnabled {
    return _remindersEnabled;
  }
}
