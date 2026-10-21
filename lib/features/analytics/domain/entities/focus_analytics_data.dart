class DailyFocusPoint {
  final DateTime date;
  final int focusMinutes;
  final int completedSessions;
  final String dayLabel;

  const DailyFocusPoint({
    required this.date,
    required this.focusMinutes,
    required this.completedSessions,
    required this.dayLabel,
  });
}

class ProjectFocusDistribution {
  final String projectId;
  final String projectName;
  final int focusMinutes;
  final double percentage;

  const ProjectFocusDistribution({
    required this.projectId,
    required this.projectName,
    required this.focusMinutes,
    required this.percentage,
  });
}

class HeatmapDayCell {
  final DateTime date;
  final int focusMinutes;
  final int intensityLevel; // 0 to 4

  const HeatmapDayCell({
    required this.date,
    required this.focusMinutes,
    required this.intensityLevel,
  });
}

class FocusAnalyticsData {
  final int totalFocusSeconds;
  final int todayFocusSeconds;
  final int weekFocusSeconds;
  final int monthFocusSeconds;
  final int completedSessionsCount;
  final int cancelledSessionsCount;
  final int interruptedSessionsCount;
  final int averageCompletedDurationSeconds;
  final int activeDaysCount;
  final int currentStreakDays;
  final List<DailyFocusPoint> last7DaysDaily;
  final List<ProjectFocusDistribution> projectBreakdown;
  final List<HeatmapDayCell> heatmapCells;
  final int totalPlannedSeconds;
  final int totalActualSecondsOnEstimated;
  final double estimationAccuracyRatio;

  const FocusAnalyticsData({
    required this.totalFocusSeconds,
    required this.todayFocusSeconds,
    required this.weekFocusSeconds,
    required this.monthFocusSeconds,
    required this.completedSessionsCount,
    required this.cancelledSessionsCount,
    required this.interruptedSessionsCount,
    required this.averageCompletedDurationSeconds,
    required this.activeDaysCount,
    required this.currentStreakDays,
    required this.last7DaysDaily,
    required this.projectBreakdown,
    required this.heatmapCells,
    required this.totalPlannedSeconds,
    required this.totalActualSecondsOnEstimated,
    required this.estimationAccuracyRatio,
  });

  String get formattedTotalTime => _formatDuration(totalFocusSeconds);
  String get formattedTodayTime => _formatDuration(todayFocusSeconds);
  String get formattedWeekTime => _formatDuration(weekFocusSeconds);
  String get formattedMonthTime => _formatDuration(monthFocusSeconds);
  String get formattedAvgDuration =>
      _formatDuration(averageCompletedDurationSeconds);

  static String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final remMinutes = minutes % 60;
      return '${hours}h ${remMinutes}m';
    }
    return '${minutes}m';
  }

  factory FocusAnalyticsData.empty() {
    return const FocusAnalyticsData(
      totalFocusSeconds: 0,
      todayFocusSeconds: 0,
      weekFocusSeconds: 0,
      monthFocusSeconds: 0,
      completedSessionsCount: 0,
      cancelledSessionsCount: 0,
      interruptedSessionsCount: 0,
      averageCompletedDurationSeconds: 0,
      activeDaysCount: 0,
      currentStreakDays: 0,
      last7DaysDaily: [],
      projectBreakdown: [],
      heatmapCells: [],
      totalPlannedSeconds: 0,
      totalActualSecondsOnEstimated: 0,
      estimationAccuracyRatio: 1.0,
    );
  }
}
