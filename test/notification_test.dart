import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:memento/features/notifications/data/datasources/local_notification_data_source.dart';
import 'package:memento/features/notifications/data/services/reminder_scheduler_service.dart';
import 'package:memento/features/notifications/domain/entities/notification_payload.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/repositories/task_repository.dart';

class MockLocalNotificationDataSource extends Mock
    implements LocalNotificationDataSource {}

class MockNotificationPreferencesRepository extends Mock
    implements NotificationPreferencesRepository {}

class MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  late MockLocalNotificationDataSource mockLocal;
  late MockNotificationPreferencesRepository mockPrefs;
  late MockTaskRepository mockTasks;
  late ReminderSchedulerService scheduler;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(
      NotificationPayload(
        id: 'fallback',
        title: 'Fallback',
        body: 'Fallback',
        type: NotificationType.taskReminder,
        route: '/tasks',
        timestamp: DateTime(2026),
      ),
    );
  });

  setUp(() {
    mockLocal = MockLocalNotificationDataSource();
    mockPrefs = MockNotificationPreferencesRepository();
    mockTasks = MockTaskRepository();
    scheduler = ReminderSchedulerService(
      localNotifications: mockLocal,
      preferencesRepository: mockPrefs,
      taskRepository: mockTasks,
    );

    when(() => mockLocal.scheduleNotification(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: any(named: 'payload'),
          channelId: any(named: 'channelId'),
        )).thenAnswer((_) async {});

    when(() => mockLocal.cancelNotification(any())).thenAnswer((_) async {});
  });

  test('Custom 25-minute lead time computes dueDateTime - 25m', () async {
    final due = DateTime.now().add(const Duration(hours: 2));
    final task = AppTask(
      id: 't_25m',
      userId: 'u1',
      title: '25m Lead Task',
      status: 'pending',
      dueDate: due,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    const prefs = NotificationPreferences(reminderLeadTimeMinutes: 25);

    await scheduler.scheduleTaskReminder(task, prefs);

    final captured = verify(() => mockLocal.scheduleNotification(
          id: any(named: 'id'),
          title: 'Task Reminder: 25m Lead Task',
          body: 'Due in 25 minutes',
          scheduledDate: captureAny(named: 'scheduledDate'),
          payload: any(named: 'payload'),
          channelId: any(named: 'channelId'),
        )).captured;

    final scheduledAt = captured.first as DateTime;
    expect(scheduledAt.difference(due.subtract(const Duration(minutes: 25))).inSeconds.abs(), lessThanOrEqualTo(1));
  });

  test('Past-trigger edge case (due in 5m, lead 25m) schedules short-delay reminder without throwing', () async {
    final due = DateTime.now().add(const Duration(minutes: 5));
    final task = AppTask(
      id: 't_edge',
      userId: 'u1',
      title: 'Soon Task',
      status: 'pending',
      dueDate: due,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    const prefs = NotificationPreferences(reminderLeadTimeMinutes: 25);

    await scheduler.scheduleTaskReminder(task, prefs);

    verify(() => mockLocal.scheduleNotification(
          id: any(named: 'id'),
          title: 'Task Reminder: Soon Task',
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: any(named: 'payload'),
          channelId: any(named: 'channelId'),
        )).called(1);
  });

  test('Focus completion schedules and cancels deterministically', () async {
    await scheduler.scheduleFocusCompletion('sess_1', const Duration(minutes: 25));
    verify(() => mockLocal.scheduleNotification(
          id: any(named: 'id'),
          title: 'Focus Session Complete',
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          payload: any(named: 'payload'),
          channelId: any(named: 'channelId'),
        )).called(1);

    await scheduler.cancelFocusCompletion('sess_1');
    verify(() => mockLocal.cancelNotification(any())).called(1);
  });
}
