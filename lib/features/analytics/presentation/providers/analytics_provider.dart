import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/analytics/domain/entities/analytics_data.dart';
export 'package:memento/features/focus/presentation/providers/focus_intelligence_providers.dart';

final analyticsProvider = Provider<AnalyticsData>((ref) {
  final projectsState = ref.watch(projectsProvider);
  final tasksState = ref.watch(tasksProvider);
  final notesState = ref.watch(notesProvider);
  final goalsState = ref.watch(goalsProvider);

  final projects = projectsState.value ?? [];
  final tasks = tasksState.value ?? [];
  final notes = notesState.value ?? [];
  final goals = goalsState.value ?? [];

  final totalProjects = projects.length;
  final totalTasks = tasks.length;
  final totalNotes = notes.length;
  final totalGoals = goals.length;

  int completedTasks = 0;
  int overdueTasks = 0;
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);

  final Map<String, int> priorityMap = {'high': 0, 'medium': 0, 'low': 0};
  final Map<String, int> statusMap = {'completed': 0, 'pending': 0, 'cancelled': 0};

  int cancelledTasks = 0;

  for (final t in tasks) {
    final isDone = t.status == 'completed';
    final isCancelled = t.status == 'cancelled';

    if (isDone) {
      completedTasks++;
      statusMap['completed'] = (statusMap['completed'] ?? 0) + 1;
    } else if (isCancelled) {
      cancelledTasks++;
      statusMap['cancelled'] = (statusMap['cancelled'] ?? 0) + 1;
    } else {
      statusMap['pending'] = (statusMap['pending'] ?? 0) + 1;
      if (t.dueDate != null) {
        final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
        if (due.isBefore(todayStart)) {
          overdueTasks++;
        }
      }
    }

    final p = (t.priority ?? 'medium').toLowerCase();
    priorityMap[p] = (priorityMap[p] ?? 0) + 1;
  }

  final remainingTasks = totalTasks - completedTasks - cancelledTasks;
  final countableTasks = totalTasks - cancelledTasks;
  final taskCompletionRate = countableTasks > 0 ? (completedTasks / countableTasks) : 0.0;

  double totalProgress = 0.0;
  for (final p in projects) {
    totalProgress += p.progress;
  }
  final averageProjectProgress = totalProjects > 0 ? (totalProgress / totalProjects) : 0.0;

  final completedGoals = goals.where((g) => g.isCompleted).length;

  return AnalyticsData(
    totalProjects: totalProjects,
    totalTasks: totalTasks,
    completedTasks: completedTasks,
    remainingTasks: remainingTasks,
    overdueTasks: overdueTasks,
    totalNotes: totalNotes,
    totalGoals: totalGoals,
    completedGoals: completedGoals,
    averageProjectProgress: averageProjectProgress,
    taskCompletionRate: taskCompletionRate,
    tasksByPriority: priorityMap,
    tasksByStatus: statusMap,
  );
});
