import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';
import 'package:memento/features/notifications/domain/entities/notification_payload.dart';
import 'package:memento/features/notifications/domain/entities/email_delivery_request.dart';
import 'package:memento/features/notifications/domain/services/email_template_service.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/notifications/data/datasources/local_notification_data_source.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_local_data_source.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_remote_data_source.dart';
import 'package:memento/features/notifications/data/repositories/notification_preferences_repository_impl.dart';
import 'package:memento/features/notifications/data/services/reminder_scheduler_service.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/repositories/task_repository.dart';

// --- FAKES ---

class FakeLocalNotificationDataSource implements LocalNotificationDataSource {
  final Map<int, Map<String, dynamic>> scheduled = {};
  final List<int> cancelled = [];
  final List<Map<String, dynamic>> shown = [];
  bool permissionGranted = true;

  @override
  Future<void> initialize({void Function(NotificationPayload payload)? onNotificationTapped}) async {}

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    NotificationPayload? payload,
    String? channelId,
  }) async {
    shown.add({
      'id': id,
      'title': title,
      'body': body,
      'payload': payload,
      'channelId': channelId,
    });
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationPayload? payload,
    String? channelId,
  }) async {
    scheduled[id] = {
      'id': id,
      'title': title,
      'body': body,
      'scheduledDate': scheduledDate,
      'payload': payload,
      'channelId': channelId,
    };
  }

  @override
  Future<bool> areNotificationsEnabled() async => permissionGranted;

  @override
  Future<void> cancelNotification(int id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    scheduled.clear();
  }
}

class FakePreferencesLocalDataSource implements NotificationPreferencesLocalDataSource {
  NotificationPreferences? cached;

  @override
  Future<NotificationPreferences?> getPreferences(String userId) async => cached;

  @override
  Future<void> savePreferences(String userId, NotificationPreferences preferences) async {
    cached = preferences;
  }

  @override
  Future<void> clearPreferences(String userId) async {
    cached = null;
  }
}

class FakePreferencesRemoteDataSource implements NotificationPreferencesRemoteDataSource {
  NotificationPreferences? remotePreferences;
  bool throwsError = false;

  @override
  Future<NotificationPreferences?> getPreferences(String userId) async {
    if (throwsError) throw Exception('Firestore connection failed');
    return remotePreferences;
  }

  @override
  Future<void> savePreferences(String userId, NotificationPreferences preferences) async {
    if (throwsError) throw Exception('Firestore write failed');
    remotePreferences = preferences;
  }

  @override
  Stream<NotificationPreferences?> watchPreferences(String userId) {
    return Stream.value(remotePreferences);
  }
}

class FakeTaskRepository implements TaskRepository {
  List<AppTask> tasks = [];

  @override
  Future<List<AppTask>> getTasks(String userId) async => tasks;

  @override
  Future<List<AppTask>> getTasksByProject(String projectId) async {
    return tasks.where((t) => t.projectId == projectId).toList();
  }

  @override
  Future<AppTask?> getTaskById(String id) async {
    final matches = tasks.where((t) => t.id == id);
    return matches.isNotEmpty ? matches.first : null;
  }

  @override
  Future<void> createTask(AppTask task) async => tasks.add(task);

  @override
  Future<void> updateTask(AppTask task) async {
    final index = tasks.indexWhere((t) => t.id == task.id);
    if (index != -1) tasks[index] = task;
  }

  @override
  Future<void> deleteTask(String id) async {
    tasks.removeWhere((t) => t.id == id);
  }
}

void main() {
  group('NotificationPreferences', () {
    test('default preferences contain expected production defaults', () {
      final prefs = NotificationPreferences.defaultPreferences();
      expect(prefs.pushEnabled, isTrue);
      expect(prefs.emailEnabled, isTrue);
      expect(prefs.taskReminders, isTrue);
      expect(prefs.upcomingDeadlines, isTrue);
      expect(prefs.overdueTasks, isTrue);
      expect(prefs.goalMilestones, isTrue);
      expect(prefs.dailySummary, isFalse);
      expect(prefs.reminderLeadTimeMinutes, equals(15));
      expect(prefs.preferredDailySummaryTime, equals('09:00'));
    });

    test('serializes to and from JSON correctly', () {
      final original = NotificationPreferences(
        pushEnabled: false,
        emailEnabled: true,
        taskReminders: true,
        upcomingDeadlines: false,
        overdueTasks: true,
        goalMilestones: false,
        dailySummary: true,
        reminderLeadTimeMinutes: 30,
        preferredDailySummaryTime: '08:30',
        updatedAt: DateTime(2026, 10, 22, 12, 0),
      );

      final json = original.toJson();
      final restored = NotificationPreferences.fromJson(json);

      expect(restored.pushEnabled, isFalse);
      expect(restored.emailEnabled, isTrue);
      expect(restored.reminderLeadTimeMinutes, equals(30));
      expect(restored.preferredDailySummaryTime, equals('08:30'));
      expect(restored.updatedAt, equals(DateTime(2026, 10, 22, 12, 0)));
    });

    test('copyWith properly updates selected fields while preserving others', () {
      final initial = NotificationPreferences.defaultPreferences();
      final updated = initial.copyWith(
        pushEnabled: false,
        reminderLeadTimeMinutes: 60,
      );

      expect(updated.pushEnabled, isFalse);
      expect(updated.emailEnabled, isTrue);
      expect(updated.reminderLeadTimeMinutes, equals(60));
      expect(updated.taskReminders, isTrue);
    });
  });

  group('NotificationPayload', () {
    test('safely resolves known app routes', () {
      final payload1 = NotificationPayload(
        id: '1',
        title: 'Task Due',
        body: 'Do something',
        type: NotificationType.taskReminder,
        route: '/tasks',
        timestamp: DateTime(2026, 10, 22),
      );
      expect(payload1.getSafeRoute(), equals('/tasks'));

      final payload2 = NotificationPayload(
        id: '2',
        title: 'Goal Reached',
        body: 'Great job',
        type: NotificationType.goalMilestone,
        route: '/goals',
        timestamp: DateTime(2026, 10, 22),
      );
      expect(payload2.getSafeRoute(), equals('/goals'));
    });

    test('falls back to safe type route on unknown or malicious routes', () {
      final untrustedPayload = NotificationPayload(
        id: 'bad',
        title: 'Exploit attempt',
        body: 'Testing',
        type: NotificationType.taskReminder,
        route: 'https://evil.com/phish',
        timestamp: DateTime(2026, 10, 22),
      );
      expect(untrustedPayload.getSafeRoute(), equals('/tasks'));

      final untrustedPathPayload = NotificationPayload(
        id: 'bad2',
        title: 'Exploit path',
        body: 'Testing',
        type: NotificationType.dailySummary,
        route: '/unknown/malicious/path',
        timestamp: DateTime(2026, 10, 22),
      );
      expect(untrustedPathPayload.getSafeRoute(), equals('/home'));
    });

    test('serializes and deserializes FCM map payloads cleanly', () {
      final map = {
        'id': 'fcm_123',
        'title': 'Test Push',
        'body': 'Message body',
        'type': 'taskReminder',
        'targetId': 'task_99',
        'route': '/tasks',
        'timestamp': '2026-10-22T10:00:00.000Z',
      };

      final payload = NotificationPayload.fromJson(map);
      expect(payload.id, equals('fcm_123'));
      expect(payload.title, equals('Test Push'));
      expect(payload.type, equals(NotificationType.taskReminder));
      expect(payload.targetId, equals('task_99'));
      expect(payload.getSafeRoute(), equals('/tasks'));
    });
  });

  group('EmailTemplateService', () {
    test('renders task reminder email with branded HTML and plain-text fallback', () {
      final email = EmailTemplateService.createTaskReminderEmail(
        to: 'user@example.com',
        taskTitle: 'Complete Q4 Strategy',
        taskDescription: 'Finalize metrics and review with team',
        dueDate: DateTime(2026, 10, 25, 17, 0),
        taskId: 'task_001',
      );

      expect(email.to, equals('user@example.com'));
      expect(email.subject, contains('Memento Reminder: Complete Q4 Strategy'));
      expect(email.htmlBody, contains('Task Reminder'));
      expect(email.htmlBody, contains('Complete Q4 Strategy'));
      expect(email.htmlBody, contains('Finalize metrics and review with team'));
      expect(email.textBody, contains('MEMENTO TASK REMINDER'));
      expect(email.textBody, contains('Due:'));
    });

    test('renders overdue task notification with urgent styling', () {
      final email = EmailTemplateService.createOverdueTaskEmail(
        to: 'user@example.com',
        taskTitle: 'Submit Tax Report',
        dueDate: DateTime(2026, 10, 20, 9, 0),
        taskId: 'task_002',
      );

      expect(email.to, equals('user@example.com'));
      expect(email.subject, contains('Overdue Task: Submit Tax Report'));
      expect(email.htmlBody, contains('Overdue Task Alert'));
      expect(email.htmlBody, contains('#EF4444')); // Red warning accent
      expect(email.textBody, contains('MEMENTO OVERDUE TASK ALERT'));
    });

    test('renders goal milestone email with encouragement tone', () {
      final email = EmailTemplateService.createGoalMilestoneEmail(
        to: 'user@example.com',
        goalTitle: 'Run 100 Kilometers',
        progressPercent: 0.5,
        goalId: 'goal_003',
      );

      expect(email.to, equals('user@example.com'));
      expect(email.subject, contains('Goal Milestone: Run 100 Kilometers'));
      expect(email.htmlBody, contains('Milestone Reached!'));
      expect(email.htmlBody, contains('50% Complete'));
      expect(email.textBody, contains('MEMENTO GOAL MILESTONE'));
    });

    test('renders diagnostic test email accurately', () {
      final email = EmailTemplateService.createDiagnosticTestEmail(
        to: 'testuser@example.com',
        userName: 'Alex',
      );

      expect(email.to, equals('testuser@example.com'));
      expect(email.subject, contains('Memento Email Delivery Verification'));
      expect(email.htmlBody, contains('Diagnostic Test Email'));
      expect(email.htmlBody, contains('Hello Alex'));
      expect(email.textBody, contains('Hello Alex'));
      expect(email.textBody, contains('MEMENTO TEST NOTIFICATION'));
    });
  });

  group('EmailDeliveryRequest', () {
    test('formats Firestore Trigger Email document schema accurately', () {
      final request = EmailDeliveryRequest(
        id: 'req_001',
        to: 'user@example.com',
        subject: 'Welcome to Memento',
        htmlBody: '<p>Welcome</p>',
        textBody: 'Welcome',
        templateName: 'account_welcome',
        createdAt: DateTime(2026, 10, 22, 10, 0),
        metadata: {'category': 'accountAlert'},
      );

      final doc = request.toFirestoreDocument('user_123');

      expect(doc['to'], equals('user@example.com'));
      expect(doc['userId'], equals('user_123'));
      expect(doc['message']['subject'], equals('Welcome to Memento'));
      expect(doc['message']['html'], equals('<p>Welcome</p>'));
      expect(doc['message']['text'], equals('Welcome'));
      expect(doc['template'], equals('account_welcome'));
      expect(doc['status'], equals('queued'));
    });
  });

  group('NotificationPreferencesRepositoryImpl', () {
    late FakePreferencesLocalDataSource localSource;
    late FakePreferencesRemoteDataSource remoteSource;
    late NotificationPreferencesRepository repo;

    setUp(() {
      localSource = FakePreferencesLocalDataSource();
      remoteSource = FakePreferencesRemoteDataSource();
      repo = NotificationPreferencesRepositoryImpl(localSource, remoteSource);
    });

    test('returns cached preferences when available without hitting remote', () async {
      final cached = NotificationPreferences.defaultPreferences().copyWith(reminderLeadTimeMinutes: 45);
      await localSource.savePreferences('user1', cached);

      final result = await repo.getPreferences('user1');
      expect(result.reminderLeadTimeMinutes, equals(45));
    });

    test('falls back to remote and caches locally when local cache is empty', () async {
      final remote = NotificationPreferences.defaultPreferences().copyWith(emailEnabled: false);
      remoteSource.remotePreferences = remote;

      final result = await repo.getPreferences('user1');
      expect(result.emailEnabled, isFalse);
      expect(localSource.cached?.emailEnabled, isFalse);
    });

    test('returns defaults and persists if neither local nor remote exists', () async {
      final result = await repo.getPreferences('user1');
      expect(result.pushEnabled, isTrue);
      expect(localSource.cached, isNotNull);
    });

    test('savePreferences writes to both local cache and remote store', () async {
      final updated = NotificationPreferences.defaultPreferences().copyWith(pushEnabled: false);
      await repo.savePreferences('user1', updated);

      expect(localSource.cached?.pushEnabled, isFalse);
      expect(remoteSource.remotePreferences?.pushEnabled, isFalse);
    });
  });

  group('ReminderSchedulerService', () {
    late FakeLocalNotificationDataSource localNotifications;
    late FakePreferencesLocalDataSource localPrefs;
    late FakePreferencesRemoteDataSource remotePrefs;
    late NotificationPreferencesRepository prefsRepo;
    late FakeTaskRepository taskRepo;
    late ReminderSchedulerService scheduler;

    setUp(() {
      localNotifications = FakeLocalNotificationDataSource();
      localPrefs = FakePreferencesLocalDataSource();
      remotePrefs = FakePreferencesRemoteDataSource();
      prefsRepo = NotificationPreferencesRepositoryImpl(localPrefs, remotePrefs);
      taskRepo = FakeTaskRepository();
      scheduler = ReminderSchedulerService(
        localNotifications: localNotifications,
        preferencesRepository: prefsRepo,
        taskRepository: taskRepo,
      );
    });

    test('schedules reminder with lead time deducted for upcoming task', () async {
      final futureDue = DateTime.now().add(const Duration(hours: 2));
      final task = AppTask(
        id: 'task_xyz_123',
        userId: 'user1',
        title: 'Review Project PRs',
        status: 'pending',
        dueDate: futureDue,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await scheduler.scheduleTaskReminder(task);

      final notificationId = 'task_xyz_123'.hashCode.abs() % 2147483647;
      expect(localNotifications.scheduled.containsKey(notificationId), isTrue);

      final scheduledEntry = localNotifications.scheduled[notificationId]!;
      expect(scheduledEntry['title'], equals('Task Reminder: Review Project PRs'));
      // Default lead time is 15 minutes
      final expectedTime = futureDue.subtract(const Duration(minutes: 15));
      expect(scheduledEntry['scheduledDate'], equals(expectedTime));
    });

    test('cancels scheduled notification when task is completed', () async {
      final task = AppTask(
        id: 'task_xyz_123',
        userId: 'user1',
        title: 'Review Project PRs',
        status: 'completed',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await scheduler.scheduleTaskReminder(task);

      final notificationId = 'task_xyz_123'.hashCode.abs() % 2147483647;
      expect(localNotifications.cancelled, contains(notificationId));
      expect(localNotifications.scheduled.containsKey(notificationId), isFalse);
    });

    test('cancels notification when task is deleted', () async {
      await scheduler.cancelTaskReminder('task_xyz_123');

      final notificationId = 'task_xyz_123'.hashCode.abs() % 2147483647;
      expect(localNotifications.cancelled, contains(notificationId));
    });

    test('skips scheduling and cancels if task reminders are disabled in preferences', () async {
      await prefsRepo.savePreferences(
        'user1',
        NotificationPreferences.defaultPreferences().copyWith(taskReminders: false),
      );

      final task = AppTask(
        id: 'task_xyz_123',
        userId: 'user1',
        title: 'Review Project PRs',
        status: 'pending',
        dueDate: DateTime.now().add(const Duration(hours: 2)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await scheduler.scheduleTaskReminder(task);

      final notificationId = 'task_xyz_123'.hashCode.abs() % 2147483647;
      expect(localNotifications.scheduled.containsKey(notificationId), isFalse);
      expect(localNotifications.cancelled, contains(notificationId));
    });

    test('schedules daily summary with user configured time when enabled', () async {
      final prefs = NotificationPreferences.defaultPreferences().copyWith(
        dailySummary: true,
        preferredDailySummaryTime: '08:30',
      );

      await scheduler.syncDailySummary('user1', prefs);

      expect(localNotifications.scheduled.containsKey(ReminderSchedulerService.dailySummaryNotificationId), isTrue);
      final scheduled = localNotifications.scheduled[ReminderSchedulerService.dailySummaryNotificationId]!;
      expect(scheduled['title'], equals('Memento Daily Briefing'));
      final scheduledDate = scheduled['scheduledDate'] as DateTime;
      expect(scheduledDate.hour, 8);
      expect(scheduledDate.minute, 30);
    });

    test('cancels daily summary when dailySummary preference is disabled', () async {
      final prefs = NotificationPreferences.defaultPreferences().copyWith(
        dailySummary: false,
      );

      await scheduler.syncDailySummary('user1', prefs);

      expect(localNotifications.cancelled, contains(ReminderSchedulerService.dailySummaryNotificationId));
    });

    test('prevents duplicates by cancelling existing schedule before rescheduling daily summary', () async {
      final prefs1 = NotificationPreferences.defaultPreferences().copyWith(
        dailySummary: true,
        preferredDailySummaryTime: '08:00',
      );
      await scheduler.syncDailySummary('user1', prefs1);

      final prefs2 = NotificationPreferences.defaultPreferences().copyWith(
        dailySummary: true,
        preferredDailySummaryTime: '09:15',
      );
      await scheduler.syncDailySummary('user1', prefs2);

      // Verify that cancellation was invoked to clear prior schedule
      expect(localNotifications.cancelled, contains(ReminderSchedulerService.dailySummaryNotificationId));
      final scheduled = localNotifications.scheduled[ReminderSchedulerService.dailySummaryNotificationId]!;
      final scheduledDate = scheduled['scheduledDate'] as DateTime;
      expect(scheduledDate.hour, 9);
      expect(scheduledDate.minute, 15);
    });

    test('respects permission state and reports permission correctly', () async {
      localNotifications.permissionGranted = false;
      final status = await localNotifications.requestPermission();
      expect(status, isFalse);
    });
  });
}
