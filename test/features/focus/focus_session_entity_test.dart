import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';

void main() {
  group('FocusSession Entity & Status Tests', () {
    test('FocusSessionStatus parses correctly from string', () {
      expect(FocusSessionStatus.fromString('running'), FocusSessionStatus.running);
      expect(FocusSessionStatus.fromString('PAUSED'), FocusSessionStatus.paused);
      expect(FocusSessionStatus.fromString('completed'), FocusSessionStatus.completed);
      expect(FocusSessionStatus.fromString('cancelled'), FocusSessionStatus.cancelled);
      expect(FocusSessionStatus.fromString('unknown_value'), FocusSessionStatus.completed);
    });

    test('Serializes to map and deserializes from map accurately', () {
      final now = DateTime(2026, 10, 19, 10, 0, 0);
      final session = FocusSession(
        id: 'session_123',
        userId: 'user_abc',
        taskId: 'task_456',
        projectId: 'proj_789',
        startTime: now,
        endTime: now.add(const Duration(minutes: 25)),
        plannedDuration: 1500,
        actualDuration: 1480,
        status: FocusSessionStatus.completed,
        interruptionCount: 2,
        createdAt: now,
        completionReason: 'completed',
      );

      final map = session.toMap();
      expect(map['id'], 'session_123');
      expect(map['userId'], 'user_abc');
      expect(map['taskId'], 'task_456');
      expect(map['projectId'], 'proj_789');
      expect(map['startTime'], now.millisecondsSinceEpoch);
      expect(map['endTime'], now.add(const Duration(minutes: 25)).millisecondsSinceEpoch);
      expect(map['plannedDuration'], 1500);
      expect(map['actualDuration'], 1480);
      expect(map['status'], 'completed');
      expect(map['interruptionCount'], 2);
      expect(map['completionReason'], 'completed');

      final deserialized = FocusSession.fromMap(map);
      expect(deserialized.id, session.id);
      expect(deserialized.userId, session.userId);
      expect(deserialized.taskId, session.taskId);
      expect(deserialized.projectId, session.projectId);
      expect(deserialized.startTime, session.startTime);
      expect(deserialized.endTime, session.endTime);
      expect(deserialized.plannedDuration, session.plannedDuration);
      expect(deserialized.actualDuration, session.actualDuration);
      expect(deserialized.status, session.status);
      expect(deserialized.interruptionCount, session.interruptionCount);
      expect(deserialized.completionReason, session.completionReason);
      expect(deserialized.isCompleted, isTrue);
      expect(deserialized.isRunning, isFalse);
    });

    test('Formats actual duration string for hours and minutes', () {
      final sessionUnderHour = FocusSession(
        id: '1',
        userId: 'u',
        startTime: DateTime.now(),
        plannedDuration: 1500,
        actualDuration: 1500, // 25 mins
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );
      expect(sessionUnderHour.formattedActualDuration, '25m 0s');

      final sessionOverHour = FocusSession(
        id: '2',
        userId: 'u',
        startTime: DateTime.now(),
        plannedDuration: 5400,
        actualDuration: 5400, // 90 mins (1h 30m)
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );
      expect(sessionOverHour.formattedActualDuration, '1h 30m');
    });

    test('copyWith produces expected updated instances', () {
      final session = FocusSession(
        id: '1',
        userId: 'u',
        startTime: DateTime.now(),
        plannedDuration: 1500,
        actualDuration: 500,
        status: FocusSessionStatus.running,
        createdAt: DateTime.now(),
      );

      final paused = session.copyWith(
        status: FocusSessionStatus.paused,
        interruptionCount: 1,
      );

      expect(paused.status, FocusSessionStatus.paused);
      expect(paused.interruptionCount, 1);
      expect(paused.actualDuration, 500);
      expect(paused.id, '1');
    });
  });
}
