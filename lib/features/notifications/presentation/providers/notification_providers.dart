import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:memento/core/storage/preferences_storage.dart';
import 'package:memento/features/auth/presentation/providers/auth_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/notifications/domain/repositories/device_token_repository.dart';
import 'package:memento/features/notifications/domain/repositories/email_queue_repository.dart';
import 'package:memento/features/notifications/data/datasources/local_notification_data_source.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_local_data_source.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_remote_data_source.dart';
import 'package:memento/features/notifications/data/datasources/device_token_remote_data_source.dart';
import 'package:memento/features/notifications/data/datasources/email_queue_remote_data_source.dart';
import 'package:memento/features/notifications/data/repositories/notification_preferences_repository_impl.dart';
import 'package:memento/features/notifications/data/repositories/device_token_repository_impl.dart';
import 'package:memento/features/notifications/data/repositories/email_queue_repository_impl.dart';
import 'package:memento/features/notifications/data/services/push_notification_service.dart';
import 'package:memento/features/notifications/data/services/reminder_scheduler_service.dart';

final localNotificationDataSourceProvider = Provider<LocalNotificationDataSource>((ref) {
  return LocalNotificationDataSourceImpl();
});

final notificationPreferencesLocalDataSourceProvider =
    Provider<NotificationPreferencesLocalDataSource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return NotificationPreferencesLocalDataSourceImpl(prefs);
});

final notificationPreferencesRemoteDataSourceProvider =
    Provider<NotificationPreferencesRemoteDataSource>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return NotificationPreferencesRemoteDataSourceImpl(firestore);
});

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>((ref) {
  return NotificationPreferencesRepositoryImpl(
    ref.watch(notificationPreferencesLocalDataSourceProvider),
    ref.watch(notificationPreferencesRemoteDataSourceProvider),
  );
});

final deviceTokenRemoteDataSourceProvider =
    Provider<DeviceTokenRemoteDataSource>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return DeviceTokenRemoteDataSourceImpl(firestore);
});

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository>((ref) {
  return DeviceTokenRepositoryImpl(
    ref.watch(deviceTokenRemoteDataSourceProvider),
  );
});

final emailQueueRemoteDataSourceProvider =
    Provider<EmailQueueRemoteDataSource>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return EmailQueueRemoteDataSourceImpl(firestore);
});

final emailQueueRepositoryProvider = Provider<EmailQueueRepository>((ref) {
  return EmailQueueRepositoryImpl(
    ref.watch(emailQueueRemoteDataSourceProvider),
  );
});

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  final service = PushNotificationService(
    fcm: FirebaseMessaging.instance,
    tokenRepository: ref.watch(deviceTokenRepositoryProvider),
    preferencesRepository: ref.watch(notificationPreferencesRepositoryProvider),
    localNotifications: ref.watch(localNotificationDataSourceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final reminderSchedulerServiceProvider = Provider<ReminderSchedulerService>((ref) {
  return ReminderSchedulerService(
    localNotifications: ref.watch(localNotificationDataSourceProvider),
    preferencesRepository: ref.watch(notificationPreferencesRepositoryProvider),
    taskRepository: ref.watch(taskRepositoryProvider),
  );
});

class NotificationPreferencesNotifier extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() async {
    final user = ref.watch(authRepositoryProvider).currentUser;
    if (user == null) {
      return const NotificationPreferences();
    }
    final repo = ref.watch(notificationPreferencesRepositoryProvider);
    final prefs = await repo.getPreferences(user.uid);
    // Synchronize daily summary state with local notification scheduler on load
    try {
      ref.read(reminderSchedulerServiceProvider).syncDailySummary(user.uid, prefs);
    } catch (_) {}
    return prefs;
  }

  Future<void> updatePreferences(NotificationPreferences preferences) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    final previous = state.value ?? const NotificationPreferences();
    // Optimistic UI update: immediate feedback without whole-screen rebuild
    state = AsyncValue.data(preferences);

    try {
      final repo = ref.read(notificationPreferencesRepositoryProvider);
      await repo.savePreferences(user.uid, preferences);
      final scheduler = ref.read(reminderSchedulerServiceProvider);
      // Trigger background scheduler sync without stalling UI
      scheduler.syncAllTaskReminders(user.uid);
      scheduler.syncDailySummary(user.uid, preferences);
    } catch (e, st) {
      // Revert upon failure
      state = AsyncValue.data(previous);
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> togglePush(bool enabled) async {
    final current = state.value ?? const NotificationPreferences();
    await updatePreferences(current.copyWith(pushEnabled: enabled));
  }

  Future<void> toggleEmail(bool enabled) async {
    final current = state.value ?? const NotificationPreferences();
    await updatePreferences(current.copyWith(emailEnabled: enabled));
  }

  Future<void> toggleCategory({
    bool? taskReminders,
    bool? upcomingDeadlines,
    bool? overdueTasks,
    bool? goalMilestones,
    bool? dailySummary,
  }) async {
    final current = state.value ?? const NotificationPreferences();
    await updatePreferences(current.copyWith(
      taskReminders: taskReminders ?? current.taskReminders,
      upcomingDeadlines: upcomingDeadlines ?? current.upcomingDeadlines,
      overdueTasks: overdueTasks ?? current.overdueTasks,
      goalMilestones: goalMilestones ?? current.goalMilestones,
      dailySummary: dailySummary ?? current.dailySummary,
    ));
  }

  Future<void> setLeadTime(int minutes) async {
    final current = state.value ?? const NotificationPreferences();
    await updatePreferences(current.copyWith(reminderLeadTimeMinutes: minutes));
  }

  Future<void> setDailySummaryTime(String timeString) async {
    final current = state.value ?? const NotificationPreferences();
    await updatePreferences(current.copyWith(preferredDailySummaryTime: timeString));
  }
}

final notificationPreferencesProvider =
    AsyncNotifierProvider<NotificationPreferencesNotifier, NotificationPreferences>(() {
  return NotificationPreferencesNotifier();
});

final notificationPermissionStatusProvider = FutureProvider<bool>((ref) async {
  final localDataSource = ref.watch(localNotificationDataSourceProvider);
  return localDataSource.areNotificationsEnabled();
});
