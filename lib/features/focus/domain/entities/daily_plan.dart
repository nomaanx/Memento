import 'package:memento/features/tasks/domain/entities/task.dart';

class PlannedTaskItem {
  final AppTask task;
  final int score;
  final String primaryReason;
  final List<String> scoreFactors;
  final int estimatedMinutes;
  final bool isDefaultEstimate;
  final bool isOverdue;
  final bool isDueToday;

  const PlannedTaskItem({
    required this.task,
    required this.score,
    required this.primaryReason,
    required this.scoreFactors,
    required this.estimatedMinutes,
    required this.isDefaultEstimate,
    required this.isOverdue,
    required this.isDueToday,
  });
}

class DailyPlan {
  final List<PlannedTaskItem> recommendedTasks;
  final int totalEstimatedMinutes;
  final int availableMinutes;
  final bool exceedsAvailableTime;
  final int pendingTaskCount;
  final String planSummary;

  const DailyPlan({
    required this.recommendedTasks,
    required this.totalEstimatedMinutes,
    required this.availableMinutes,
    required this.exceedsAvailableTime,
    required this.pendingTaskCount,
    required this.planSummary,
  });

  factory DailyPlan.empty([int availableMinutes = 120]) {
    return DailyPlan(
      recommendedTasks: const [],
      totalEstimatedMinutes: 0,
      availableMinutes: availableMinutes,
      exceedsAvailableTime: false,
      pendingTaskCount: 0,
      planSummary: 'No pending tasks to prioritize. You are all caught up!',
    );
  }
}
