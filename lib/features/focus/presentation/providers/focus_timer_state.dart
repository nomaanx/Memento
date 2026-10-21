import 'package:memento/features/focus/domain/entities/focus_session.dart';

class FocusTimerState {
  final FocusSession? currentSession;
  final int plannedDurationSeconds;
  final int elapsedSeconds;
  final int remainingSeconds;
  final FocusSessionStatus status;
  final String? selectedTaskId;
  final String? selectedProjectId;
  final int interruptionCount;
  final DateTime? sessionStartTime;
  final DateTime? currentIntervalStart;
  final int accumulatedActiveSeconds;
  final bool isCompletedSummaryVisible;
  final FocusSession? lastCompletedSession;

  const FocusTimerState({
    this.currentSession,
    this.plannedDurationSeconds = 25 * 60, // Default: 25 minutes
    this.elapsedSeconds = 0,
    this.remainingSeconds = 25 * 60,
    this.status = FocusSessionStatus.completed, // Idle state
    this.selectedTaskId,
    this.selectedProjectId,
    this.interruptionCount = 0,
    this.sessionStartTime,
    this.currentIntervalStart,
    this.accumulatedActiveSeconds = 0,
    this.isCompletedSummaryVisible = false,
    this.lastCompletedSession,
  });

  bool get isIdle =>
      status == FocusSessionStatus.completed &&
      sessionStartTime == null &&
      !isCompletedSummaryVisible;

  bool get isRunning => status == FocusSessionStatus.running;
  bool get isPaused => status == FocusSessionStatus.paused;
  bool get isCompleted => status == FocusSessionStatus.completed;
  bool get isCancelled => status == FocusSessionStatus.cancelled;

  double get progress {
    if (plannedDurationSeconds <= 0) return 0.0;
    return (elapsedSeconds / plannedDurationSeconds).clamp(0.0, 1.0);
  }

  String get formattedRemainingTime {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    final minStr = minutes.toString().padLeft(2, '0');
    final secStr = seconds.toString().padLeft(2, '0');
    return '$minStr:$secStr';
  }

  String get formattedElapsedTime {
    final minutes = elapsedSeconds ~/ 60;
    final seconds = elapsedSeconds % 60;
    final minStr = minutes.toString().padLeft(2, '0');
    final secStr = seconds.toString().padLeft(2, '0');
    return '$minStr:$secStr';
  }

  FocusTimerState copyWith({
    FocusSession? currentSession,
    bool clearCurrentSession = false,
    int? plannedDurationSeconds,
    int? elapsedSeconds,
    int? remainingSeconds,
    FocusSessionStatus? status,
    String? selectedTaskId,
    bool clearTaskId = false,
    String? selectedProjectId,
    bool clearProjectId = false,
    int? interruptionCount,
    DateTime? sessionStartTime,
    bool clearSessionStartTime = false,
    DateTime? currentIntervalStart,
    bool clearCurrentIntervalStart = false,
    int? accumulatedActiveSeconds,
    bool? isCompletedSummaryVisible,
    FocusSession? lastCompletedSession,
  }) {
    return FocusTimerState(
      currentSession:
          clearCurrentSession ? null : (currentSession ?? this.currentSession),
      plannedDurationSeconds:
          plannedDurationSeconds ?? this.plannedDurationSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      status: status ?? this.status,
      selectedTaskId:
          clearTaskId ? null : (selectedTaskId ?? this.selectedTaskId),
      selectedProjectId: clearProjectId
          ? null
          : (selectedProjectId ?? this.selectedProjectId),
      interruptionCount: interruptionCount ?? this.interruptionCount,
      sessionStartTime: clearSessionStartTime
          ? null
          : (sessionStartTime ?? this.sessionStartTime),
      currentIntervalStart: clearCurrentIntervalStart
          ? null
          : (currentIntervalStart ?? this.currentIntervalStart),
      accumulatedActiveSeconds:
          accumulatedActiveSeconds ?? this.accumulatedActiveSeconds,
      isCompletedSummaryVisible:
          isCompletedSummaryVisible ?? this.isCompletedSummaryVisible,
      lastCompletedSession:
          lastCompletedSession ?? this.lastCompletedSession,
    );
  }
}
