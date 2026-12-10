import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/repositories/focus_session_repository.dart';
import 'package:memento/features/focus/data/datasources/focus_session_local_data_source.dart';
import 'package:memento/features/focus/data/repositories/focus_session_repository_impl.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/notifications/presentation/providers/notification_providers.dart';

class FocusTimerNotifier extends Notifier<FocusTimerState> {
  final FocusSessionRepository? _injectedRepository;
  final DateTime Function() _nowProvider;
  Timer? _ticker;

  FocusTimerNotifier({
    FocusSessionRepository? repository,
    DateTime Function()? nowProvider,
  })  : _injectedRepository = repository,
        _nowProvider = nowProvider ?? DateTime.now;

  FocusSessionRepository get _repo =>
      _injectedRepository ?? ref.read(focusSessionRepositoryProvider);

  String get _userId => _repoUserId();

  String _repoUserId() {
    try {
      final user = ref.read(currentUserIdProvider);
      return user.isNotEmpty ? user : 'local_user';
    } catch (_) {
      return 'local_user';
    }
  }

  @override
  FocusTimerState build() {
    ref.onDispose(() {
      _ticker?.cancel();
    });
    return const FocusTimerState();
  }

  /// Change planned duration (e.g. 25m, 45m, 60m, custom)
  void selectDuration(int seconds) {
    if (state.isRunning || state.isPaused) return; // Cannot change while running
    if (seconds <= 0) return;
    state = state.copyWith(
      plannedDurationSeconds: seconds,
      remainingSeconds: seconds,
      elapsedSeconds: 0,
      accumulatedActiveSeconds: 0,
    );
  }

  /// Select linked task (and auto-derive project if provided)
  void selectTask(String? taskId, {String? projectId}) {
    if (state.isRunning || state.isPaused) return;
    state = state.copyWith(
      selectedTaskId: taskId,
      clearTaskId: taskId == null,
      selectedProjectId: projectId ?? state.selectedProjectId,
    );
  }

  /// Select linked project
  void selectProject(String? projectId) {
    if (state.isRunning || state.isPaused) return;
    state = state.copyWith(
      selectedProjectId: projectId,
      clearProjectId: projectId == null,
    );
  }

  /// Start a new focus session
  Future<void> startSession({
    String? taskId,
    String? projectId,
    int? durationSeconds,
  }) async {
    if (state.isRunning) return;

    final now = _nowProvider();
    final plannedDuration = durationSeconds ?? state.plannedDurationSeconds;
    final task = taskId ?? state.selectedTaskId;
    final project = projectId ?? state.selectedProjectId;

    final session = FocusSession(
      id: const Uuid().v4(),
      userId: _userId,
      taskId: task,
      projectId: project,
      startTime: now,
      plannedDuration: plannedDuration,
      actualDuration: 0,
      status: FocusSessionStatus.running,
      interruptionCount: 0,
      createdAt: now,
    );

    // Save initial running state to DB
    await _repo.createSession(session);

    state = state.copyWith(
      currentSession: session,
      plannedDurationSeconds: plannedDuration,
      elapsedSeconds: 0,
      remainingSeconds: plannedDuration,
      status: FocusSessionStatus.running,
      selectedTaskId: task,
      selectedProjectId: project,
      interruptionCount: 0,
      sessionStartTime: now,
      currentIntervalStart: now,
      accumulatedActiveSeconds: 0,
      isCompletedSummaryVisible: false,
    );

    _startTicker();
    _scheduleFocusAlert(session.id, plannedDuration);
  }

  void _scheduleFocusAlert(String sessionId, int seconds) {
    try {
      ref
          .read(reminderSchedulerServiceProvider)
          .scheduleFocusCompletion(sessionId, Duration(seconds: seconds));
    } catch (_) {}
  }

  void _cancelFocusAlert(String sessionId) {
    try {
      ref.read(reminderSchedulerServiceProvider).cancelFocusCompletion(sessionId);
    } catch (_) {}
  }

  /// Pause current active session
  Future<void> pauseSession() async {
    if (!state.isRunning) return;

    _ticker?.cancel();
    final now = _nowProvider();
    final intervalElapsed = state.currentIntervalStart != null
        ? now.difference(state.currentIntervalStart!).inSeconds
        : 0;
    final newAccumulated = state.accumulatedActiveSeconds + intervalElapsed;
    final newInterruptionCount = state.interruptionCount + 1;
    final cappedElapsed = newAccumulated.clamp(0, state.plannedDurationSeconds);
    final remaining = (state.plannedDurationSeconds - cappedElapsed).clamp(0, state.plannedDurationSeconds);

    final updatedSession = state.currentSession?.copyWith(
      status: FocusSessionStatus.paused,
      actualDuration: cappedElapsed,
      interruptionCount: newInterruptionCount,
    );

    if (updatedSession != null) {
      await _repo.updateSession(updatedSession);
    }

    state = state.copyWith(
      currentSession: updatedSession,
      status: FocusSessionStatus.paused,
      elapsedSeconds: cappedElapsed,
      remainingSeconds: remaining,
      accumulatedActiveSeconds: cappedElapsed,
      clearCurrentIntervalStart: true,
      interruptionCount: newInterruptionCount,
    );
  }

  /// Resume paused session
  Future<void> resumeSession() async {
    if (!state.isPaused) return;

    final now = _nowProvider();
    final updatedSession = state.currentSession?.copyWith(
      status: FocusSessionStatus.running,
    );

    if (updatedSession != null) {
      await _repo.updateSession(updatedSession);
    }

    state = state.copyWith(
      currentSession: updatedSession,
      status: FocusSessionStatus.running,
      currentIntervalStart: now,
    );

    _startTicker();
    _scheduleFocusAlert(session.id, plannedDuration);
  }

  void _scheduleFocusAlert(String sessionId, int seconds) {
    try {
      ref
          .read(reminderSchedulerServiceProvider)
          .scheduleFocusCompletion(sessionId, Duration(seconds: seconds));
    } catch (_) {}
  }

  void _cancelFocusAlert(String sessionId) {
    try {
      ref.read(reminderSchedulerServiceProvider).cancelFocusCompletion(sessionId);
    } catch (_) {}
  }

  /// Complete current session (manually or when timer hits zero)
  Future<void> completeSession({String reason = 'completed'}) async {
    if (!state.isRunning && !state.isPaused) return;

    _ticker?.cancel();
    final now = _nowProvider();

    int finalElapsed = state.accumulatedActiveSeconds;
    if (state.isRunning && state.currentIntervalStart != null) {
      finalElapsed += now.difference(state.currentIntervalStart!).inSeconds;
    }
    // Cannot exceed planned duration by more than a reasonable buffer or clamp
    final cappedElapsed = finalElapsed > 0 ? finalElapsed : 1;

    final completedSession = (state.currentSession ?? FocusSession(
      id: const Uuid().v4(),
      userId: _userId,
      taskId: state.selectedTaskId,
      projectId: state.selectedProjectId,
      startTime: state.sessionStartTime ?? now.subtract(Duration(seconds: cappedElapsed)),
      plannedDuration: state.plannedDurationSeconds,
      actualDuration: cappedElapsed,
      status: FocusSessionStatus.completed,
      interruptionCount: state.interruptionCount,
      createdAt: state.sessionStartTime ?? now,
    )).copyWith(
      endTime: now,
      status: FocusSessionStatus.completed,
      actualDuration: cappedElapsed,
      completionReason: reason,
      interruptionCount: state.interruptionCount,
    );

    await _repo.updateSession(completedSession);

    state = state.copyWith(
      clearCurrentSession: true,
      status: FocusSessionStatus.completed,
      elapsedSeconds: cappedElapsed,
      remainingSeconds: 0,
      clearSessionStartTime: true,
      clearCurrentIntervalStart: true,
      accumulatedActiveSeconds: cappedElapsed,
      isCompletedSummaryVisible: true,
      lastCompletedSession: completedSession,
    );

    // Refresh history
    _notifyHistoryChanged();
  }

  /// Cancel current session without falsely recording completion
  Future<void> cancelSession({String reason = 'user_cancelled'}) async {
    if (!state.isRunning && !state.isPaused) return;

    _ticker?.cancel();
    final now = _nowProvider();

    int finalElapsed = state.accumulatedActiveSeconds;
    if (state.isRunning && state.currentIntervalStart != null) {
      finalElapsed += now.difference(state.currentIntervalStart!).inSeconds;
    }

    final cancelledSession = state.currentSession?.copyWith(
      endTime: now,
      status: FocusSessionStatus.cancelled,
      actualDuration: finalElapsed,
      completionReason: reason,
      interruptionCount: state.interruptionCount,
    );

    if (cancelledSession != null) {
      await _repo.updateSession(cancelledSession);
    }

    state = state.copyWith(
      clearCurrentSession: true,
      status: FocusSessionStatus.cancelled,
      elapsedSeconds: 0,
      remainingSeconds: state.plannedDurationSeconds,
      clearSessionStartTime: true,
      clearCurrentIntervalStart: true,
      accumulatedActiveSeconds: 0,
      isCompletedSummaryVisible: false,
    );

    _notifyHistoryChanged();
  }

  /// Dismiss the completion summary dialog / banner
  void dismissCompletionSummary() {
    state = state.copyWith(
      isCompletedSummaryVisible: false,
      elapsedSeconds: 0,
      remainingSeconds: state.plannedDurationSeconds,
      accumulatedActiveSeconds: 0,
    );
  }

  /// Reset to clean idle state
  void reset() {
    if (state.isRunning) return;
    _ticker?.cancel();
    state = FocusTimerState(
      plannedDurationSeconds: state.plannedDurationSeconds,
      remainingSeconds: state.plannedDurationSeconds,
      selectedTaskId: state.selectedTaskId,
      selectedProjectId: state.selectedProjectId,
    );
  }

  /// Ticker method: computes elapsed & remaining time from timestamps
  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _tick();
    });
  }

  void _tick() {
    if (!state.isRunning || state.currentIntervalStart == null) return;

    final now = _nowProvider();
    final intervalElapsed = now.difference(state.currentIntervalStart!).inSeconds;
    final totalElapsed = state.accumulatedActiveSeconds + intervalElapsed;
    final remaining = state.plannedDurationSeconds - totalElapsed;

    if (remaining <= 0) {
      // Session time is up! Auto-complete
      completeSession(reason: 'completed');
    } else {
      state = state.copyWith(
        elapsedSeconds: totalElapsed,
        remainingSeconds: remaining,
      );
    }
  }

  void _notifyHistoryChanged() {
    try {
      ref.invalidate(focusSessionHistoryProvider);
      ref.invalidate(allFocusSessionsProvider);
    } catch (_) {}
  }
}

// Global providers
final focusSessionRepositoryProvider = Provider<FocusSessionRepository>((ref) {
  return FocusSessionRepositoryImpl(
    FocusSessionLocalDataSourceImpl(DatabaseHelper.instance),
  );
});

final currentUserIdProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider.notifier).currentUser;
  return user?.uid ?? 'local_user';
});

final focusSessionHistoryProvider =
    FutureProvider<List<FocusSession>>((ref) async {
  final repo = ref.watch(focusSessionRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  return repo.getRecentSessions(userId, limit: 50);
});

final focusTimerProvider =
    NotifierProvider<FocusTimerNotifier, FocusTimerState>(() {
  return FocusTimerNotifier();
});
