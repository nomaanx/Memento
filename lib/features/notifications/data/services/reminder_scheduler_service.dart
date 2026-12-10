import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/tasks/domain/repositories/task_repository.dart';
import 'package:memento/features/notifications/domain/entities/notification_payload.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/notifications/data/datasources/local_notification_data_source.dart';

class ReminderSchedulerService {
  final LocalNotificationDataSource localNotifications;
  final NotificationPreferencesRepository preferencesRepository;
  final TaskRepository taskRepository;

  ReminderSchedulerService({
    required this.localNotifications,
    required this.preferencesRepository,
    required this.taskRepository,
  });

  /// Generates a deterministic, positive 31-bit integer notification ID from a task ID.
  int _generateNotificationId(String taskId) {
    return taskId.hashCode.abs() % 2147483647;
  }

  /// Generates a distinct deterministic notification ID for overdue reminders.
  int _generateOverdueNotificationId(String taskId) {
    return ('${taskId}_overdue').hashCode.abs() % 2147483647;
  }

  final Set<String> _notifiedOverdueTaskIds = <String>{};
  final Set<String> _notifiedCompletedTaskIds = <String>{};
  static const String _notifiedOverduePrefsKey = 'notified_overdue_task_ids';
  bool _loadedOverduePrefs = false;

  Future<void> _ensureOverduePrefsLoaded() async {
    if (_loadedOverduePrefs) return;
    _loadedOverduePrefs = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_notifiedOverduePrefsKey) ?? const <String>[];
      _notifiedOverdueTaskIds.addAll(saved);
    } catch (_) {}
  }

  Future<void> _markOverdueNotified(String taskId) async {
    _notifiedOverdueTaskIds.add(taskId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _notifiedOverduePrefsKey,
        _notifiedOverdueTaskIds.toList(),
      );
    } catch (_) {}
  }

  /// Triggers an immediate local notification when a task transitions to completed.
  Future<void> onTaskCompleted(AppTask task, [NotificationPreferences? cachedPreferences]) async {
    final upcomingId = _generateNotificationId(task.id);
    final overdueId = _generateOverdueNotificationId(task.id);

    try {
      await localNotifications.cancelNotification(upcomingId);
      await localNotifications.cancelNotification(overdueId);
    } catch (e) {
      debugPrint('[REMINDER] Failed to cancel reminders on completion: $e');
    }

    if (_notifiedCompletedTaskIds.contains(task.id)) {
      return;
    }

    try {
      final prefs = cachedPreferences ?? await preferencesRepository.getPreferences(task.userId);
      if (!prefs.pushEnabled || !prefs.taskReminders) {
        return;
      }

      _notifiedCompletedTaskIds.add(task.id);
      final payload = NotificationPayload(
        id: 'task_completed_${task.id}',
        title: 'Task Completed',
        body: '"${task.title}" has been marked complete.',
        type: NotificationType.taskReminder,
        targetId: task.id,
        route: '/tasks',
        timestamp: DateTime.now(),
        data: {'taskId': task.id, 'status': 'completed'},
      );

      await localNotifications.showNotification(
        id: upcomingId,
        title: payload.title,
        body: payload.body,
        payload: payload,
        channelId: LocalNotificationDataSourceImpl.updatesChannelId,
      );
      debugPrint('[REMINDER] Sent completion notification for task "${task.title}" (id=$upcomingId)');
    } catch (e) {
      debugPrint('[REMINDER] Failed to send completion notification: $e');
    }
  }

  /// Schedules or updates a local reminder (and overdue reminder) for a specific task.
  Future<void> scheduleTaskReminder(AppTask task, [NotificationPreferences? cachedPreferences]) async {
    final notificationId = _generateNotificationId(task.id);
    final overdueId = _generateOverdueNotificationId(task.id);

    // Cancel existing reminders if task is marked complete or has no due date
    if (task.status == 'completed' || task.status == 'cancelled') {
      await localNotifications.cancelNotification(notificationId);
      await localNotifications.cancelNotification(overdueId);
      debugPrint('[REMINDER] Task ${task.id} is ${task.status}. Cancelled notifications id=$notificationId, overdueId=$overdueId');
      return;
    }

    // Task is active/reopened: allow future completion notification if completed again
    _notifiedCompletedTaskIds.remove(task.id);

    if (task.dueDate == null) {
      await localNotifications.cancelNotification(notificationId);
      await localNotifications.cancelNotification(overdueId);
      return;
    }

    final prefs = cachedPreferences ?? await preferencesRepository.getPreferences(task.userId);
    final now = DateTime.now();

    // 1. Upcoming task reminder
    if (!prefs.pushEnabled || !prefs.taskReminders) {
      debugPrint('[REMINDER] Skipping task reminder: Task reminders disabled in user preferences.');
      await localNotifications.cancelNotification(notificationId);
    } else {
      final leadTimeMinutes = prefs.reminderLeadTimeMinutes;
      var scheduledDate = task.dueDate!.subtract(Duration(minutes: leadTimeMinutes));

      if (scheduledDate.isBefore(now)) {
        if (task.dueDate!.isAfter(now)) {
          // Lead time is larger than remaining time until due; schedule a short-delay reminder.
          scheduledDate = now.add(const Duration(seconds: 5));
        } else {
          await localNotifications.cancelNotification(notificationId);
          debugPrint('[REMINDER] Due date is in the past: $scheduledDate (now: $now). Skipping upcoming schedule.');
          scheduledDate = DateTime.fromMillisecondsSinceEpoch(0);
        }
      }

      if (scheduledDate.millisecondsSinceEpoch > 0) {
        final payload = NotificationPayload(
          id: 'task_${task.id}',
          title: 'Task Reminder: ${task.title}',
          body: leadTimeMinutes > 0
              ? 'Due in $leadTimeMinutes minutes'
              : 'Task is due now',
          type: NotificationType.taskReminder,
          targetId: task.id,
          route: '/tasks',
          timestamp: scheduledDate,
          data: {'taskId': task.id, 'dueDate': task.dueDate!.toIso8601String()},
        );

        await localNotifications.scheduleNotification(
          id: notificationId,
          title: payload.title,
          body: payload.body,
          scheduledDate: scheduledDate,
          payload: payload,
        );
        debugPrint('[REMINDER] Scheduled reminder for task "${task.title}" at $scheduledDate (id=$notificationId)');
      }
    }

    // 2. Overdue task reminder
    if (!prefs.pushEnabled || !prefs.overdueTasks) {
      await localNotifications.cancelNotification(overdueId);
    } else {
      await _ensureOverduePrefsLoaded();
      final overdueAt = TaskDueDateUtils.effectiveDueInstant(task.dueDate!);
      if (overdueAt.isAfter(now)) {
        final overduePayload = NotificationPayload(
          id: 'task_overdue_${task.id}',
          title: 'Task Overdue: ${task.title}',
          body: 'This task is past its due time.',
          type: NotificationType.overdueTask,
          targetId: task.id,
          route: '/tasks',
          timestamp: overdueAt,
          data: {'taskId': task.id, 'dueDate': task.dueDate!.toIso8601String()},
        );

        await localNotifications.scheduleNotification(
          id: overdueId,
          title: overduePayload.title,
          body: overduePayload.body,
          scheduledDate: overdueAt,
          payload: overduePayload,
        );
        debugPrint('[REMINDER] Scheduled overdue reminder for task "${task.title}" at $overdueAt (id=$overdueId)');
      } else if (!_notifiedOverdueTaskIds.contains(task.id)) {
        await _markOverdueNotified(task.id);
        final overduePayload = NotificationPayload(
          id: 'task_overdue_${task.id}',
          title: 'Task Overdue: ${task.title}',
          body: 'This task is past its due time.',
          type: NotificationType.overdueTask,
          targetId: task.id,
          route: '/tasks',
          timestamp: now,
          data: {'taskId': task.id, 'dueDate': task.dueDate!.toIso8601String()},
        );

        await localNotifications.showNotification(
          id: overdueId,
          title: overduePayload.title,
          body: overduePayload.body,
          payload: overduePayload,
        );
        debugPrint('[REMINDER] Sent immediate overdue notification for already-overdue task "${task.title}" (id=$overdueId)');
      }
    }
  }

  int _generateFocusNotificationId(String sessionId) {
    return ('focus_$sessionId').hashCode & 0x7FFFFFFF;
  }

  /// Schedules an exact completion alert for an active Focus Studio session.
  Future<void> scheduleFocusCompletion(
    String sessionId,
    Duration remainingDuration,
  ) async {
    if (remainingDuration <= Duration.zero) return;
    final id = _generateFocusNotificationId(sessionId);
    final scheduledDate = DateTime.now().add(remainingDuration);
    final payload = NotificationPayload(
      id: 'focus_$sessionId',
      title: 'Focus Session Complete',
      body: 'Your focus session has finished. Great work!',
      type: NotificationType.taskReminder,
      targetId: sessionId,
      route: '/focus',
      timestamp: scheduledDate,
      data: {'sessionId': sessionId},
    );
    await localNotifications.scheduleNotification(
      id: id,
      title: payload.title,
      body: payload.body,
      scheduledDate: scheduledDate,
      payload: payload,
    );
    debugPrint('[REMINDER] Scheduled focus completion at $scheduledDate (id=$id)');
  }

  /// Cancels a scheduled Focus Studio completion alert on pause or cancel.
  Future<void> cancelFocusCompletion(String sessionId) async {
    final id = _generateFocusNotificationId(sessionId);
    await localNotifications.cancelNotification(id);
    debugPrint('[REMINDER] Cancelled focus completion (id=$id)');
  }

  /// Cancels a scheduled task reminder when task is deleted.
  Future<void> cancelTaskReminder(String taskId) async {
    final notificationId = _generateNotificationId(taskId);
    final overdueId = _generateOverdueNotificationId(taskId);
    await localNotifications.cancelNotification(notificationId);
    await localNotifications.cancelNotification(overdueId);
    _notifiedOverdueTaskIds.remove(taskId);
    _notifiedCompletedTaskIds.remove(taskId);
    debugPrint('[REMINDER] Cancelled task reminders for taskId=$taskId (id=$notificationId, overdueId=$overdueId)');
  }

  /// Resynchronizes all pending tasks for a user, rescheduling active reminders and clearing stale ones.
  Future<void> syncAllTaskReminders(String userId) async {
    try {
      final prefs = await preferencesRepository.getPreferences(userId);
      final tasks = await taskRepository.getTasks(userId);
      int scheduledCount = 0;

      for (final task in tasks) {
        if (task.status != 'completed' && task.dueDate != null) {
          await scheduleTaskReminder(task, prefs);
          scheduledCount++;
        } else {
          await cancelTaskReminder(task.id);
        }
      }
      debugPrint('[REMINDER] Synchronized $scheduledCount task reminders for user: $userId');
    } catch (e) {
      debugPrint('[REMINDER] Failed to sync task reminders: $e');
    }
  }

  static const int dailySummaryNotificationId = 999999;

  /// Synchronizes the daily summary scheduled notification according to user preferences.
  Future<void> syncDailySummary(String userId, [NotificationPreferences? cachedPreferences]) async {
    try {
      final prefs = cachedPreferences ?? await preferencesRepository.getPreferences(userId);

      if (!prefs.pushEnabled || !prefs.dailySummary) {
        await localNotifications.cancelNotification(dailySummaryNotificationId);
        debugPrint('[REMINDER] Daily summary disabled. Cancelled notification id=$dailySummaryNotificationId');
        return;
      }

      int hour = 9;
      int minute = 0;
      try {
        final parts = prefs.preferredDailySummaryTime.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0]) ?? 9;
          minute = int.tryParse(parts[1]) ?? 0;
        }
      } catch (_) {
        hour = 9;
        minute = 0;
      }

      final now = DateTime.now();
      var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final payload = NotificationPayload(
        id: 'daily_summary',
        title: 'Memento Daily Briefing',
        body: 'Review your roadmap, upcoming deadlines, and focus goals for today.',
        type: NotificationType.dailySummary,
        route: '/dashboard',
        timestamp: scheduledDate,
      );

      // Cancel previous scheduled instance to guarantee idempotency and avoid duplicates
      await localNotifications.cancelNotification(dailySummaryNotificationId);

      await localNotifications.scheduleNotification(
        id: dailySummaryNotificationId,
        title: payload.title,
        body: payload.body,
        scheduledDate: scheduledDate,
        payload: payload,
        channelId: LocalNotificationDataSourceImpl.updatesChannelId,
      );
      debugPrint('[REMINDER] Scheduled daily summary notification at $scheduledDate (id=$dailySummaryNotificationId)');
    } catch (e) {
      debugPrint('[REMINDER] Failed to schedule daily summary: $e');
    }
  }

  /// Cancels any scheduled daily summary notification.
  Future<void> cancelDailySummary() async {
    await localNotifications.cancelNotification(dailySummaryNotificationId);
    debugPrint('[REMINDER] Cancelled daily summary notification id=$dailySummaryNotificationId');
  }
}
