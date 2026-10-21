import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/focus/data/datasources/focus_session_local_data_source.dart';
import 'package:memento/features/focus/data/repositories/focus_session_repository_impl.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/repositories/focus_session_repository.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

export 'focus_timer_notifier.dart';
export 'focus_timer_state.dart';

final focusSessionLocalDataSourceProvider =
    Provider<FocusSessionLocalDataSource>((ref) {
  return FocusSessionLocalDataSourceImpl(DatabaseHelper.instance);
});

final defaultFocusSessionRepositoryProvider =
    Provider<FocusSessionRepository>((ref) {
  final local = ref.watch(focusSessionLocalDataSourceProvider);
  return FocusSessionRepositoryImpl(local);
});

final focusUserIdProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider.notifier).currentUser;
  return user?.uid ?? 'local_user';
});

final allFocusSessionsProvider =
    FutureProvider<List<FocusSession>>((ref) async {
  final repo = ref.watch(defaultFocusSessionRepositoryProvider);
  final userId = ref.watch(focusUserIdProvider);
  return repo.getSessions(userId);
});

class TaskFocusStats {
  final int totalFocusSeconds;
  final int completedSessionsCount;
  final DateTime? mostRecentSession;

  const TaskFocusStats({
    required this.totalFocusSeconds,
    required this.completedSessionsCount,
    this.mostRecentSession,
  });

  String get formattedTotalTime {
    final minutes = totalFocusSeconds ~/ 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final remMinutes = minutes % 60;
      return '${hours}h ${remMinutes}m';
    }
    return '${minutes}m';
  }
}

final taskFocusStatsProvider =
    Provider.family<TaskFocusStats, String>((ref, taskId) {
  final sessionsAsync = ref.watch(allFocusSessionsProvider);
  final sessions = sessionsAsync.value ?? [];

  final taskSessions = sessions.where((s) => s.taskId == taskId).toList();
  int totalSec = 0;
  int completedCount = 0;
  DateTime? recent;

  for (final s in taskSessions) {
    totalSec += s.actualDuration;
    if (s.isCompleted) {
      completedCount++;
    }
    if (recent == null || s.startTime.isAfter(recent)) {
      recent = s.startTime;
    }
  }

  return TaskFocusStats(
    totalFocusSeconds: totalSec,
    completedSessionsCount: completedCount,
    mostRecentSession: recent,
  );
});

class ProjectFocusStats {
  final int totalFocusSeconds;
  final int totalSessionsCount;
  final int completedSessionsCount;
  final int interruptedSessionsCount;
  final int tasksWithFocusCount;

  const ProjectFocusStats({
    required this.totalFocusSeconds,
    required this.totalSessionsCount,
    required this.completedSessionsCount,
    required this.interruptedSessionsCount,
    required this.tasksWithFocusCount,
  });

  String get formattedTotalTime {
    final minutes = totalFocusSeconds ~/ 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final remMinutes = minutes % 60;
      return '${hours}h ${remMinutes}m';
    }
    return '${minutes}m';
  }
}

final projectFocusStatsProvider =
    Provider.family<ProjectFocusStats, String>((ref, projectId) {
  final sessionsAsync = ref.watch(allFocusSessionsProvider);
  final tasksAsync = ref.watch(tasksProvider);

  final sessions = sessionsAsync.value ?? [];
  final tasks = tasksAsync.value ?? [];

  // Project task ids
  final projectTaskIds =
      tasks.where((t) => t.projectId == projectId).map((t) => t.id).toSet();

  final projectSessions = sessions.where((s) {
    return s.projectId == projectId ||
        (s.taskId != null && projectTaskIds.contains(s.taskId));
  }).toList();

  int totalSec = 0;
  int completed = 0;
  int interrupted = 0;
  final focusedTaskIds = <String>{};

  for (final s in projectSessions) {
    totalSec += s.actualDuration;
    if (s.isCompleted) completed++;
    if (s.interruptionCount > 0 || s.isCancelled) interrupted++;
    if (s.taskId != null && projectTaskIds.contains(s.taskId)) {
      focusedTaskIds.add(s.taskId!);
    }
  }

  return ProjectFocusStats(
    totalFocusSeconds: totalSec,
    totalSessionsCount: projectSessions.length,
    completedSessionsCount: completed,
    interruptedSessionsCount: interrupted,
    tasksWithFocusCount: focusedTaskIds.length,
  );
});
