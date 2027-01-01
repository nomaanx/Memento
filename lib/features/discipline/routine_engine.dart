import 'dart:math';

enum RoutineCategory {
  faith,
  health,
  personal,
  signalFoundry,
  vela,
  erp,
  atlas,
  relay,
  sentinel,
  signalOs,
  signalDesk,
  academics,
  family,
  reviews,
  recovery,
}

enum RoutinePriority { high, medium, low, optional }

enum RoutineTaskState {
  scheduled,
  active,
  awaitingVerification,
  completed,
  completedLate,
  missed,
  failedVerification,
  skippedApproved,
}

class RoutineTaskItem {
  final String id;
  final String title;
  final RoutineCategory category;
  final DateTime scheduledStart;
  final DateTime deadline;
  final RoutinePriority priority;
  final bool requiresVerification;
  final int? penaltyOverrideMinutes;
  final RoutineTaskState state;
  final DateTime? completedAt;

  const RoutineTaskItem({
    required this.id,
    required this.title,
    required this.category,
    required this.scheduledStart,
    required this.deadline,
    this.priority = RoutinePriority.medium,
    this.requiresVerification = false,
    this.penaltyOverrideMinutes,
    this.state = RoutineTaskState.scheduled,
    this.completedAt,
  });

  int get penaltyMinutes {
    if (penaltyOverrideMinutes != null) return penaltyOverrideMinutes!;
    switch (priority) {
      case RoutinePriority.high:
        return 10;
      case RoutinePriority.medium:
        return 5;
      case RoutinePriority.low:
        return 3;
      case RoutinePriority.optional:
        return 2;
    }
  }

  RoutineTaskItem copyWith({
    RoutineTaskState? state,
    DateTime? completedAt,
  }) {
    return RoutineTaskItem(
      id: id,
      title: title,
      category: category,
      scheduledStart: scheduledStart,
      deadline: deadline,
      priority: priority,
      requiresVerification: requiresVerification,
      penaltyOverrideMinutes: penaltyOverrideMinutes,
      state: state ?? this.state,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

class PenaltyDeduction {
  final String taskId;
  final String taskTitle;
  final int minutes;
  final DateTime appliedAt;

  const PenaltyDeduction({
    required this.taskId,
    required this.taskTitle,
    required this.minutes,
    required this.appliedAt,
  });
}

class RoutineEngine {
  /// Evaluates tasks at [now], marking past-deadline incomplete tasks as missed
  /// and applying penalties at most once per task ID.
  static ({
    List<RoutineTaskItem> updatedTasks,
    List<PenaltyDeduction> newPenalties,
  }) evaluateDeadlines({
    required List<RoutineTaskItem> tasks,
    required DateTime now,
    required Set<String> alreadyPenalizedTaskIds,
  }) {
    final updated = <RoutineTaskItem>[];
    final newPenalties = <PenaltyDeduction>[];

    for (final task in tasks) {
      final isTerminal = task.state == RoutineTaskState.completed ||
          task.state == RoutineTaskState.completedLate ||
          task.state == RoutineTaskState.missed ||
          task.state == RoutineTaskState.skippedApproved;

      if (!isTerminal && now.isAfter(task.deadline)) {
        final missedTask = task.copyWith(state: RoutineTaskState.missed);
        updated.add(missedTask);
        if (!alreadyPenalizedTaskIds.contains(task.id)) {
          alreadyPenalizedTaskIds.add(task.id);
          newPenalties.add(
            PenaltyDeduction(
              taskId: task.id,
              taskTitle: task.title,
              minutes: task.penaltyMinutes,
              appliedAt: now,
            ),
          );
        }
      } else {
        updated.add(task);
      }
    }

    return (updatedTasks: updated, newPenalties: newPenalties);
  }

  /// Calculates effective Instagram allowance: max(0, baseLimit - min(maxPenalty, totalPenalties)).
  static int calculateEffectiveInstagramAllowance({
    required int baseLimitMinutes,
    required List<PenaltyDeduction> penalties,
    int? maxDailyPenaltyMinutes,
  }) {
    final rawPenalty = penalties.fold<int>(0, (sum, p) => sum + p.minutes);
    final cappedPenalty = maxDailyPenaltyMinutes != null
        ? min(rawPenalty, maxDailyPenaltyMinutes)
        : rawPenalty;
    return max(0, baseLimitMinutes - cappedPenalty);
  }

  /// Returns true if a day qualifies for a streak:
  /// - Recovery Sundays never break a streak.
  /// - Otherwise >= [completionThreshold] (default 0.80) of eligible tasks completed
  ///   and zero missed high-priority tasks.
  static bool isSuccessfulStreakDay({
    required List<RoutineTaskItem> tasks,
    required bool isRecoverySunday,
    double completionThreshold = 0.80,
  }) {
    if (isRecoverySunday) return true;
    final eligible = tasks
        .where((t) => t.state != RoutineTaskState.skippedApproved)
        .toList();
    if (eligible.isEmpty) return true;

    final missedHigh = eligible.any(
      (t) =>
          t.priority == RoutinePriority.high &&
          t.state == RoutineTaskState.missed,
    );
    if (missedHigh) return false;

    final completedCount = eligible
        .where((t) =>
            t.state == RoutineTaskState.completed ||
            t.state == RoutineTaskState.completedLate)
        .length;
    return (completedCount / eligible.length) >= completionThreshold;
  }
}
