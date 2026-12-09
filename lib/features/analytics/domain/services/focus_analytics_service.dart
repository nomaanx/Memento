import 'package:intl/intl.dart';
import 'package:memento/features/analytics/domain/entities/focus_analytics_data.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

class FocusAnalyticsService {
  const FocusAnalyticsService();

  FocusAnalyticsData calculate({
    required List<FocusSession> sessions,
    required List<Project> projects,
    required List<AppTask> tasks,
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    // Monday of current week
    final weekStart = todayStart.subtract(Duration(days: todayStart.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    int totalFocusSec = 0;
    int todayFocusSec = 0;
    int weekFocusSec = 0;
    int monthFocusSec = 0;
    int completedCount = 0;
    int cancelledCount = 0;
    int interruptedCount = 0;
    int totalCompletedSec = 0;

    int totalPlannedSec = 0;
    int totalActualSecOnEstimated = 0;

    final Set<String> activeDaysSet = {};
    final Map<String, int> dailyMinutesMap = {};

    for (final s in sessions) {
      if (s.isCancelled) {
        cancelledCount++;
      }

      if (s.interruptionCount > 0) {
        interruptedCount++;
      }

      // Exclude cancelled, running, or invalid sessions from completed focus metrics
      if (!s.isCompleted || s.actualDuration <= 0) {
        continue;
      }

      final sDate = DateTime(s.startTime.year, s.startTime.month, s.startTime.day);
      final dateKey = '${sDate.year}-${sDate.month.toString().padLeft(2, '0')}-${sDate.day.toString().padLeft(2, '0')}';
      final duration = s.actualDuration;

      completedCount++;
      totalFocusSec += duration;
      totalCompletedSec += duration;

      if (s.plannedDuration > 0) {
        totalPlannedSec += s.plannedDuration;
        totalActualSecOnEstimated += duration;
      }

      activeDaysSet.add(dateKey);
      dailyMinutesMap[dateKey] = (dailyMinutesMap[dateKey] ?? 0) + (duration ~/ 60);

      // Time range checks based on session local date
      if (!s.startTime.isBefore(todayStart)) {
        todayFocusSec += duration;
      }
      if (!s.startTime.isBefore(weekStart)) {
        weekFocusSec += duration;
      }
      if (!s.startTime.isBefore(monthStart)) {
        monthFocusSec += duration;
      }
    }

    final avgCompletedDuration = completedCount > 0 ? totalCompletedSec ~/ completedCount : 0;

    // Calculate current streak based on days with completed focus
    int streak = 0;
    DateTime checkDate = todayStart;
    final todayKey = '${todayStart.year}-${todayStart.month.toString().padLeft(2, '0')}-${todayStart.day.toString().padLeft(2, '0')}';
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final yesterdayKey = '${yesterdayStart.year}-${yesterdayStart.month.toString().padLeft(2, '0')}-${yesterdayStart.day.toString().padLeft(2, '0')}';

    if (activeDaysSet.contains(todayKey)) {
      checkDate = todayStart;
    } else if (activeDaysSet.contains(yesterdayKey)) {
      checkDate = yesterdayStart;
    } else {
      checkDate = todayStart.subtract(const Duration(days: 2));
    }

    while (true) {
      final k = '${checkDate.year}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';
      if (activeDaysSet.contains(k)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Last 7 days daily data
    final List<DailyFocusPoint> last7Days = [];
    final dayFormat = DateFormat('E');
    for (int i = 6; i >= 0; i--) {
      final d = todayStart.subtract(Duration(days: i));
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final mins = dailyMinutesMap[k] ?? 0;
      final completedOnDay = sessions
          .where((s) =>
              s.isCompleted &&
              s.startTime.year == d.year &&
              s.startTime.month == d.month &&
              s.startTime.day == d.day)
          .length;

      last7Days.add(DailyFocusPoint(
        date: d,
        focusMinutes: mins,
        completedSessions: completedOnDay,
        dayLabel: dayFormat.format(d),
      ));
    }

    // Project breakdown: only completed sessions with positive duration
    final Map<String, int> projectMinutesMap = {};
    final Map<String, String> projectNameMap = {
      for (final p in projects) p.id: p.name,
    };
    final Map<String, String?> taskProjectMap = {
      for (final t in tasks) t.id: t.projectId,
    };

    for (final s in sessions) {
      if (!s.isCompleted || s.actualDuration <= 0) continue;
      String? projId = s.projectId;
      if (projId == null && s.taskId != null) {
        projId = taskProjectMap[s.taskId];
      }
      final key = projId ?? 'unassigned';
      projectMinutesMap[key] =
          (projectMinutesMap[key] ?? 0) + (s.actualDuration ~/ 60);
    }

    final totalMinutesAll = totalFocusSec ~/ 60;
    final List<ProjectFocusDistribution> projectBreakdown = [];
    projectMinutesMap.forEach((pId, mins) {
      final name = pId == 'unassigned'
          ? 'Free / Direct Focus'
          : (projectNameMap[pId] ?? 'Project $pId');
      final pct = totalMinutesAll > 0 ? (mins / totalMinutesAll) : 0.0;
      projectBreakdown.add(ProjectFocusDistribution(
        projectId: pId,
        projectName: name,
        focusMinutes: mins,
        percentage: pct,
      ));
    });
    projectBreakdown.sort((a, b) => b.focusMinutes.compareTo(a.focusMinutes));

    // Heatmap: 35 days (5 weeks of 7 days)
    final List<HeatmapDayCell> heatmap = [];
    for (int i = 34; i >= 0; i--) {
      final d = todayStart.subtract(Duration(days: i));
      final k = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final mins = dailyMinutesMap[k] ?? 0;

      int level = 0;
      if (mins > 0 && mins <= 25) {
        level = 1;
      } else if (mins > 25 && mins <= 50) {
        level = 2;
      } else if (mins > 50 && mins <= 90) {
        level = 3;
      } else if (mins > 90) {
        level = 4;
      }

      heatmap.add(HeatmapDayCell(
        date: d,
        focusMinutes: mins,
        intensityLevel: level,
      ));
    }

    final double estAccuracy = totalPlannedSec > 0
        ? (totalActualSecOnEstimated / totalPlannedSec)
        : 1.0;

    return FocusAnalyticsData(
      totalFocusSeconds: totalFocusSec,
      todayFocusSeconds: todayFocusSec,
      weekFocusSeconds: weekFocusSec,
      monthFocusSeconds: monthFocusSec,
      completedSessionsCount: completedCount,
      cancelledSessionsCount: cancelledCount,
      interruptedSessionsCount: interruptedCount,
      averageCompletedDurationSeconds: avgCompletedDuration,
      activeDaysCount: activeDaysSet.length,
      currentStreakDays: streak,
      last7DaysDaily: last7Days,
      projectBreakdown: projectBreakdown,
      heatmapCells: heatmap,
      totalPlannedSeconds: totalPlannedSec,
      totalActualSecondsOnEstimated: totalActualSecOnEstimated,
      estimationAccuracyRatio: estAccuracy,
    );
  }
}
