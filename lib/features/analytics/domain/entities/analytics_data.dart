class AnalyticsData {
  final int totalProjects;
  final int totalTasks;
  final int completedTasks;
  final int remainingTasks;
  final int overdueTasks;
  final int totalNotes;
  final int totalGoals;
  final int completedGoals;
  final double averageProjectProgress;
  final double taskCompletionRate;
  final Map<String, int> tasksByPriority;
  final Map<String, int> tasksByStatus;

  const AnalyticsData({
    required this.totalProjects,
    required this.totalTasks,
    required this.completedTasks,
    required this.remainingTasks,
    required this.overdueTasks,
    required this.totalNotes,
    required this.totalGoals,
    required this.completedGoals,
    required this.averageProjectProgress,
    required this.taskCompletionRate,
    required this.tasksByPriority,
    required this.tasksByStatus,
  });

  factory AnalyticsData.empty() {
    return const AnalyticsData(
      totalProjects: 0,
      totalTasks: 0,
      completedTasks: 0,
      remainingTasks: 0,
      overdueTasks: 0,
      totalNotes: 0,
      totalGoals: 0,
      completedGoals: 0,
      averageProjectProgress: 0.0,
      taskCompletionRate: 0.0,
      tasksByPriority: {'high': 0, 'medium': 0, 'low': 0},
      tasksByStatus: {'completed': 0, 'pending': 0},
    );
  }
}
