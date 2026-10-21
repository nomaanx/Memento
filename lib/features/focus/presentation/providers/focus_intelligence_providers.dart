import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/analytics/domain/entities/focus_analytics_data.dart';
import 'package:memento/features/analytics/domain/services/focus_analytics_service.dart';
import 'package:memento/features/focus/domain/entities/daily_plan.dart';
import 'package:memento/features/focus/domain/entities/productivity_insight.dart';
import 'package:memento/features/focus/domain/services/daily_planner_engine.dart';
import 'package:memento/features/focus/domain/services/productivity_insights_engine.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

// Analytics Calculation Service & Provider
final focusAnalyticsServiceProvider = Provider<FocusAnalyticsService>((ref) {
  return const FocusAnalyticsService();
});

final focusAnalyticsProvider = Provider<FocusAnalyticsData>((ref) {
  final service = ref.watch(focusAnalyticsServiceProvider);
  final sessionsAsync = ref.watch(allFocusSessionsProvider);
  final projectsAsync = ref.watch(projectsProvider);
  final tasksAsync = ref.watch(tasksProvider);

  final sessions = sessionsAsync.value ?? [];
  final projects = projectsAsync.value ?? [];
  final tasks = tasksAsync.value ?? [];

  return service.calculate(
    sessions: sessions,
    projects: projects,
    tasks: tasks,
  );
});

// Insights Engine & Provider
final productivityInsightsEngineProvider =
    Provider<ProductivityInsightsEngine>((ref) {
  return const ProductivityInsightsEngine();
});

final productivityInsightsProvider =
    Provider<List<ProductivityInsight>>((ref) {
  final engine = ref.watch(productivityInsightsEngineProvider);
  final sessions = ref.watch(allFocusSessionsProvider).value ?? [];
  final projects = ref.watch(projectsProvider).value ?? [];
  final tasks = ref.watch(tasksProvider).value ?? [];
  final goals = ref.watch(goalsProvider).value ?? [];
  final analytics = ref.watch(focusAnalyticsProvider);

  return engine.generateInsights(
    sessions: sessions,
    projects: projects,
    tasks: tasks,
    goals: goals,
    analytics: analytics,
  );
});

// Daily Planner Engine & Providers
final dailyPlannerEngineProvider = Provider<DailyPlannerEngine>((ref) {
  return const DailyPlannerEngine();
});

final availableTimeMinutesProvider =
    NotifierProvider<AvailableTimeNotifier, int>(AvailableTimeNotifier.new);

class AvailableTimeNotifier extends Notifier<int> {
  @override
  int build() => 120; // Default 2 hours

  void setTime(int minutes) => state = minutes;
}

final dismissedTaskIdsProvider =
    NotifierProvider<DismissedTasksNotifier, Set<String>>(
        DismissedTasksNotifier.new);

class DismissedTasksNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void dismiss(String taskId) {
    state = {...state, taskId};
  }

  void reset() {
    state = {};
  }
}

final dailyPlanProvider = Provider<DailyPlan>((ref) {
  final engine = ref.watch(dailyPlannerEngineProvider);
  final tasks = ref.watch(tasksProvider).value ?? [];
  final availableMinutes = ref.watch(availableTimeMinutesProvider);
  final dismissed = ref.watch(dismissedTaskIdsProvider);

  return engine.generatePlan(
    tasks: tasks,
    availableMinutes: availableMinutes,
    dismissedTaskIds: dismissed,
  );
});
