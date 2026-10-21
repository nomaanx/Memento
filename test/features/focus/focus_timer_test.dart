import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/repositories/focus_session_repository.dart';
import 'package:memento/features/focus/presentation/providers/focus_timer_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FakeFocusSessionRepository implements FocusSessionRepository {
  final List<FocusSession> sessions = [];

  @override
  Future<List<FocusSession>> getSessions(String userId) async {
    return sessions.where((s) => s.userId == userId).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsByTask(String taskId) async {
    return sessions.where((s) => s.taskId == taskId).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsByProject(String projectId) async {
    return sessions.where((s) => s.projectId == projectId).toList();
  }

  @override
  Future<List<FocusSession>> getRecentSessions(String userId, {int limit = 20}) async {
    return sessions.where((s) => s.userId == userId).take(limit).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsInDateRange(String userId, DateTime start, DateTime end) async {
    return sessions
        .where((s) =>
            s.userId == userId &&
            s.startTime.isAfter(start.subtract(const Duration(milliseconds: 1))) &&
            s.startTime.isBefore(end.add(const Duration(milliseconds: 1))))
        .toList();
  }

  @override
  Future<FocusSession?> getSessionById(String id) async {
    return sessions.where((s) => s.id == id).firstOrNull;
  }

  @override
  Future<FocusSession?> getActiveSession(String userId) async {
    return sessions
        .where((s) => s.userId == userId && (s.isRunning || s.isPaused))
        .firstOrNull;
  }

  @override
  Future<void> createSession(FocusSession session) async {
    sessions.add(session);
  }

  @override
  Future<void> updateSession(FocusSession session) async {
    final idx = sessions.indexWhere((s) => s.id == session.id);
    if (idx != -1) {
      sessions[idx] = session;
    } else {
      sessions.add(session);
    }
  }

  @override
  Future<void> deleteSession(String id) async {
    sessions.removeWhere((s) => s.id == id);
  }
}

void main() {
  group('Focus Timer Engine Unit Tests', () {
    late FakeFocusSessionRepository repository;
    late DateTime currentTime;

    setUp(() {
      repository = FakeFocusSessionRepository();
      currentTime = DateTime(2026, 10, 19, 9, 0, 0);
    });

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [
          focusSessionRepositoryProvider.overrideWithValue(repository),
          currentUserIdProvider.overrideWithValue('test_user'),
          focusTimerProvider.overrideWith(() => FocusTimerNotifier(
                repository: repository,
                nowProvider: () => currentTime,
              )),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('Initial state is idle with 25 minutes duration default', () {
      final container = createContainer();
      final timer = container.read(focusTimerProvider);

      expect(timer.plannedDurationSeconds, 25 * 60);
      expect(timer.remainingSeconds, 25 * 60);
      expect(timer.elapsedSeconds, 0);
      expect(timer.isIdle, isTrue);
      expect(timer.isRunning, isFalse);
    });

    test('Selecting duration updates planned and remaining seconds', () {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      notifier.selectDuration(45 * 60);
      final state = container.read(focusTimerProvider);

      expect(state.plannedDurationSeconds, 45 * 60);
      expect(state.remainingSeconds, 45 * 60);
      expect(state.elapsedSeconds, 0);
    });

    test('Starting a session creates a running session in repository', () async {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      await notifier.startSession(taskId: 'task_1', projectId: 'proj_1');
      final state = container.read(focusTimerProvider);

      expect(state.isRunning, isTrue);
      expect(state.selectedTaskId, 'task_1');
      expect(state.selectedProjectId, 'proj_1');
      expect(repository.sessions.length, 1);
      expect(repository.sessions.first.status, FocusSessionStatus.running);
      expect(repository.sessions.first.taskId, 'task_1');
      expect(repository.sessions.first.projectId, 'proj_1');
    });

    test('Pausing session calculates active elapsed time and increments interruptions', () async {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      await notifier.startSession(durationSeconds: 1500); // 25 mins

      // Advance clock by 500 seconds
      currentTime = currentTime.add(const Duration(seconds: 500));

      await notifier.pauseSession();
      final state = container.read(focusTimerProvider);

      expect(state.isPaused, isTrue);
      expect(state.elapsedSeconds, 500);
      expect(state.remainingSeconds, 1000);
      expect(state.accumulatedActiveSeconds, 500);
      expect(state.interruptionCount, 1);
      expect(repository.sessions.first.status, FocusSessionStatus.paused);
      expect(repository.sessions.first.actualDuration, 500);
    });

    test('Time spent paused is NOT counted towards active focus time', () async {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      await notifier.startSession(durationSeconds: 1500);

      // Work for 300 seconds
      currentTime = currentTime.add(const Duration(seconds: 300));
      await notifier.pauseSession();

      // Idle for 1000 seconds while paused
      currentTime = currentTime.add(const Duration(seconds: 1000));

      // Resume
      await notifier.resumeSession();

      // Work for another 200 seconds
      currentTime = currentTime.add(const Duration(seconds: 200));

      await notifier.completeSession();
      final state = container.read(focusTimerProvider);

      // Total active elapsed time should be exactly 300 + 200 = 500 seconds
      expect(state.accumulatedActiveSeconds, 500);
      expect(state.elapsedSeconds, 500);
      expect(state.status, FocusSessionStatus.completed);
      expect(repository.sessions.first.actualDuration, 500);
      expect(repository.sessions.first.status, FocusSessionStatus.completed);
    });

    test('Cancelling session marks status as cancelled without recording as completed', () async {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      await notifier.startSession(durationSeconds: 1500);
      currentTime = currentTime.add(const Duration(seconds: 400));

      await notifier.cancelSession(reason: 'user_cancelled');
      final state = container.read(focusTimerProvider);

      expect(state.status, FocusSessionStatus.cancelled);
      expect(repository.sessions.first.status, FocusSessionStatus.cancelled);
      expect(repository.sessions.first.actualDuration, 400);
      expect(repository.sessions.first.completionReason, 'user_cancelled');
    });

    test('Reset restores timer to clean state', () {
      final container = createContainer();
      final notifier = container.read(focusTimerProvider.notifier);

      notifier.selectDuration(60 * 60);
      notifier.selectTask('task_x');
      notifier.reset();

      final state = container.read(focusTimerProvider);
      expect(state.plannedDurationSeconds, 60 * 60);
      expect(state.remainingSeconds, 60 * 60);
      expect(state.elapsedSeconds, 0);
      expect(state.isIdle, isTrue);
    });
  });
}
