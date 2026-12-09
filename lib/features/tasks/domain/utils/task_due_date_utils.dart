import 'package:memento/features/tasks/domain/entities/task.dart';

/// Centralized utilities for task due dates, due times, and overdue evaluation.
class TaskDueDateUtils {
  TaskDueDateUtils._();

  /// Returns `true` if [dueDate] has an explicit time component selected.
  /// Legacy date-only tasks have `00:00:00.000` in local time.
  static bool hasExplicitDueTime(DateTime dueDate) {
    final local = dueDate.toLocal();
    return local.hour != 0 ||
        local.minute != 0 ||
        local.second != 0 ||
        local.millisecond != 0;
  }

  /// Returns the effective local instant after which a pending task becomes overdue.
  ///
  /// - Tasks with an explicit due time: the exact local due timestamp.
  /// - Legacy date-only tasks: the end of that local calendar day (23:59:59.999).
  static DateTime effectiveDueInstant(DateTime dueDate) {
    final local = dueDate.toLocal();
    if (hasExplicitDueTime(local)) {
      return local;
    }
    return DateTime(local.year, local.month, local.day, 23, 59, 59, 999);
  }

  /// Centralized overdue check used across Tasks, Dashboard, Calendar,
  /// Notifications, Analytics, and AI Agent context.
  static bool isTaskOverdue(AppTask task, {DateTime? now}) {
    if (task.dueDate == null) return false;
    if (task.status == 'completed' || task.status == 'cancelled') return false;
    final current = (now ?? DateTime.now()).toLocal();
    return current.isAfter(effectiveDueInstant(task.dueDate!));
  }
}
