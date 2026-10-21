import 'package:memento/features/analytics/domain/entities/focus_analytics_data.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/entities/productivity_insight.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

class ProductivityInsightsEngine {
  const ProductivityInsightsEngine();

  List<ProductivityInsight> generateInsights({
    required List<FocusSession> sessions,
    required List<Project> projects,
    required List<AppTask> tasks,
    required List<Goal> goals,
    required FocusAnalyticsData analytics,
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final insights = <ProductivityInsight>[];

    // Rule A: Consistency
    final recent7DaysActive = analytics.last7DaysDaily
        .where((d) => d.focusMinutes > 0 || d.completedSessions > 0)
        .length;

    if (recent7DaysActive >= 4) {
      insights.add(ProductivityInsight(
        id: 'consistency_strong',
        category: InsightCategory.consistency,
        title: 'Strong Focus Cadence',
        explanation: 'You maintained regular focus sessions across most days this week.',
        evidence: 'Active on $recent7DaysActive of the last 7 days with ${analytics.currentStreakDays} consecutive days.',
        recommendation: 'Protect your preferred focus hours to keep this momentum steady.',
        severity: InsightSeverity.positive,
        suggestedActionRoute: '/focus',
        suggestedActionLabel: 'Focus Studio',
        applicablePeriod: 'Last 7 Days',
        generatedAt: now,
      ));
    } else if (recent7DaysActive >= 1) {
      insights.add(ProductivityInsight(
        id: 'consistency_building',
        category: InsightCategory.consistency,
        title: 'Developing Consistency',
        explanation: 'You recorded focus sessions on some days this week.',
        evidence: 'Focus logged on $recent7DaysActive of the past 7 days.',
        recommendation: 'Try scheduling a recurring 25-minute focus block at the same time each day.',
        severity: InsightSeverity.info,
        suggestedActionRoute: '/focus',
        suggestedActionLabel: 'Start Session',
        applicablePeriod: 'Last 7 Days',
        generatedAt: now,
      ));
    } else {
      insights.add(ProductivityInsight(
        id: 'consistency_starter',
        category: InsightCategory.consistency,
        title: 'Ready for Your First Session',
        explanation: 'No focus sessions were recorded in the last 7 days.',
        evidence: '0 active focus days logged recently.',
        recommendation: 'Start with a short 25-minute Pomodoro session to kick off your focus habit.',
        severity: InsightSeverity.suggestion,
        suggestedActionRoute: '/focus',
        suggestedActionLabel: 'Start 25m Session',
        applicablePeriod: 'Last 7 Days',
        generatedAt: now,
      ));
    }

    // Rule B: Focus Trend (Current 7 days vs Previous 7 days)
    final prev7DaysStart = todayStart.subtract(const Duration(days: 14));
    final current7DaysStart = todayStart.subtract(const Duration(days: 7));

    int currentPeriodSec = 0;
    int prevPeriodSec = 0;

    for (final s in sessions) {
      if (s.actualDuration <= 0) continue;
      if (!s.startTime.isBefore(current7DaysStart) && s.startTime.isBefore(now)) {
        currentPeriodSec += s.actualDuration;
      } else if (!s.startTime.isBefore(prev7DaysStart) && s.startTime.isBefore(current7DaysStart)) {
        prevPeriodSec += s.actualDuration;
      }
    }

    final curMins = currentPeriodSec ~/ 60;
    final prevMins = prevPeriodSec ~/ 60;

    if (prevMins == 0) {
      insights.add(ProductivityInsight(
        id: 'trend_baseline',
        category: InsightCategory.focusTrend,
        title: 'Establishing Focus Baseline',
        explanation: 'There is insufficient historical data from the previous week to measure a comparative trend.',
        evidence: 'Current week: $curMins min, Previous week: 0 min.',
        recommendation: 'Continue tracking your sessions to unlock week-over-week velocity trends.',
        severity: InsightSeverity.info,
        applicablePeriod: 'Week-over-Week',
        generatedAt: now,
      ));
    } else {
      final change = curMins - prevMins;
      final pct = ((change / prevMins) * 100).abs().toInt();
      if (change > 0) {
        insights.add(ProductivityInsight(
          id: 'trend_upward',
          category: InsightCategory.focusTrend,
          title: 'Focus Time Upward Trend',
          explanation: 'Your active focus time increased compared to the previous week.',
          evidence: '$curMins min focused this week vs $prevMins min last week (+$pct%).',
          recommendation: 'Notice which project drove the increase and replicate that focus structure.',
          severity: InsightSeverity.positive,
          applicablePeriod: 'Week-over-Week',
          generatedAt: now,
        ));
      } else {
        insights.add(ProductivityInsight(
          id: 'trend_downward',
          category: InsightCategory.focusTrend,
          title: 'Shift in Focus Volume',
          explanation: 'You recorded fewer focus minutes this week than the previous week.',
          evidence: '$curMins min focused this week compared to $prevMins min last week (-$pct%).',
          recommendation: 'Review whether other commitments or administrative tasks took priority.',
          severity: InsightSeverity.info,
          applicablePeriod: 'Week-over-Week',
          generatedAt: now,
        ));
      }
    }

    // Rule C: Task Carryover (Overdue tasks)
    final overdueTasks = tasks.where((t) {
      if (t.status == 'completed' || t.dueDate == null) return false;
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      return due.isBefore(todayStart);
    }).toList();

    if (overdueTasks.isNotEmpty) {
      insights.add(ProductivityInsight(
        id: 'task_carryover',
        category: InsightCategory.taskCarryover,
        title: 'Overdue Task Carryover',
        explanation: 'Several tasks have passed their deadlines and remain incomplete.',
        evidence: '${overdueTasks.length} task${overdueTasks.length > 1 ? 's' : ''} overdue (e.g. "${overdueTasks.first.title}").',
        recommendation: 'Review and reschedule these tasks or split them into smaller focus sessions rather than letting them linger.',
        severity: InsightSeverity.warning,
        suggestedActionRoute: '/tasks',
        suggestedActionLabel: 'Review Tasks',
        applicablePeriod: 'Current Backlog',
        generatedAt: now,
      ));
    }

    // Rule D: Project Attention
    for (final p in projects) {
      final pTasks = tasks.where((t) => t.projectId == p.id).toList();
      final pPending = pTasks.where((t) => t.status != 'completed').toList();
      final pSessions = sessions.where((s) => s.projectId == p.id).toList();

      if (pPending.length >= 3 && pSessions.isEmpty) {
        insights.add(ProductivityInsight(
          id: 'project_attention_${p.id}',
          category: InsightCategory.projectAttention,
          title: 'Unattended Workspace: ${p.name}',
          explanation: 'This workspace has multiple pending tasks but no tracked focus sessions.',
          evidence: '${pPending.length} pending tasks with 0 focus sessions recorded.',
          recommendation: 'Consider allocating a dedicated focus block to gain traction on "${p.name}".',
          severity: InsightSeverity.suggestion,
          suggestedActionRoute: '/focus?projectId=${p.id}',
          suggestedActionLabel: 'Focus on Project',
          applicablePeriod: 'All-time',
          generatedAt: now,
        ));
        break; // Show at most one project attention insight
      }
    }

    // Rule E: Focus Distribution
    if (analytics.projectBreakdown.isNotEmpty && analytics.totalFocusSeconds > 0) {
      final topProject = analytics.projectBreakdown.first;
      final pct = (topProject.percentage * 100).toInt();
      if (pct >= 50 && analytics.projectBreakdown.length > 1) {
        insights.add(ProductivityInsight(
          id: 'focus_distribution_heavy',
          category: InsightCategory.focusDistribution,
          title: 'Concentrated Focus: ${topProject.projectName}',
          explanation: 'The majority of your logged focus time was dedicated to a single project.',
          evidence: '$pct% of total focus time (${topProject.focusMinutes} min) spent on "${topProject.projectName}".',
          recommendation: 'Verify whether secondary projects or maintenance tasks require balanced attention.',
          severity: InsightSeverity.info,
          applicablePeriod: 'Historical',
          generatedAt: now,
        ));
      }
    }

    // Rule F: Estimation Accuracy
    if (analytics.completedSessionsCount >= 3 && analytics.totalPlannedSeconds > 0) {
      final ratio = analytics.estimationAccuracyRatio;
      final pct = (ratio * 100).toInt();
      if (ratio > 1.25) {
        insights.add(ProductivityInsight(
          id: 'estimation_exceeded',
          category: InsightCategory.estimationAccuracy,
          title: 'Sessions Tending to Exceed Planned Time',
          explanation: 'Your sessions frequently run longer than initially planned.',
          evidence: 'Actual tracked focus is averaging $pct% of planned session duration.',
          recommendation: 'Consider selecting 45m or 60m blocks instead of 25m to match your actual work pace.',
          severity: InsightSeverity.suggestion,
          applicablePeriod: 'All Completed Sessions',
          generatedAt: now,
        ));
      } else if (ratio < 0.75) {
        insights.add(ProductivityInsight(
          id: 'estimation_shorter',
          category: InsightCategory.estimationAccuracy,
          title: 'Sessions Completing Ahead of Plan',
          explanation: 'You tend to complete or stop focus sessions before the planned duration expires.',
          evidence: 'Actual tracked focus is averaging $pct% of planned duration.',
          recommendation: 'Selecting shorter 25-minute intervals may better align with your session length.',
          severity: InsightSeverity.suggestion,
          applicablePeriod: 'All Completed Sessions',
          generatedAt: now,
        ));
      }
    }

    // Rule G: Goal Progress
    for (final g in goals) {
      if (!g.isCompleted && g.deadline != null) {
        final daysLeft = g.deadline!.difference(todayStart).inDays;
        if (daysLeft >= 0 && daysLeft <= 7 && g.progressPercentage < 0.5) {
          final pct = (g.progressPercentage * 100).toInt();
          insights.add(ProductivityInsight(
            id: 'goal_deadline_urgency_${g.id}',
            category: InsightCategory.goalProgress,
            title: 'Goal Approaching Deadline: ${g.title}',
            explanation: 'This goal has an upcoming deadline and is currently below 50% completion.',
            evidence: '$pct% achieved with $daysLeft day${daysLeft == 1 ? '' : 's'} remaining until deadline.',
            recommendation: 'Prioritize focus blocks on milestones directly impacting this goal.',
            severity: InsightSeverity.warning,
            suggestedActionRoute: '/goals',
            suggestedActionLabel: 'View Goal',
            applicablePeriod: 'Upcoming Deadline',
            generatedAt: now,
          ));
          break;
        }
      }
    }

    // Rule H: Weekly Reflection
    final completedTasksThisWeek = tasks.where((t) {
      return t.status == 'completed' &&
          !t.updatedAt.isBefore(todayStart.subtract(const Duration(days: 7)));
    }).length;

    insights.add(ProductivityInsight(
      id: 'weekly_reflection',
      category: InsightCategory.weeklyReflection,
      title: 'Weekly Productivity Reflection',
      explanation: 'A consolidated summary of your focus activity over the past 7 days.',
      evidence: '${analytics.formattedWeekTime} focused this week, $completedTasksThisWeek tasks completed, ${overdueTasks.length} overdue.',
      recommendation: overdueTasks.isEmpty
          ? 'Great job keeping your task list clean and on schedule!'
          : 'Dedicate your next session to clearing carryover tasks.',
      severity: overdueTasks.isEmpty ? InsightSeverity.positive : InsightSeverity.info,
      applicablePeriod: 'Past 7 Days',
      generatedAt: now,
    ));

    return insights;
  }
}
