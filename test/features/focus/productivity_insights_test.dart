import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/analytics/domain/services/focus_analytics_service.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/entities/productivity_insight.dart';
import 'package:memento/features/focus/domain/services/productivity_insights_engine.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

void main() {
  group('ProductivityInsightsEngine Unit Tests', () {
    const engine = ProductivityInsightsEngine();
    const analyticsService = FocusAnalyticsService();
    final fixedNow = DateTime(2026, 10, 19, 12, 0, 0);

    test('Generates baseline and starter insights when user has no prior history', () {
      final analytics = analyticsService.calculate(
        sessions: [],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      final insights = engine.generateInsights(
        sessions: [],
        projects: [],
        tasks: [],
        goals: [],
        analytics: analytics,
        referenceNow: fixedNow,
      );

      expect(insights.isNotEmpty, isTrue);
      // Contains starter consistency insight
      final consistency = insights.firstWhere((i) => i.category == InsightCategory.consistency);
      expect(consistency.id, 'consistency_starter');
      expect(consistency.severity, InsightSeverity.suggestion);

      // Contains baseline trend insight explaining lack of comparative data
      final trend = insights.firstWhere((i) => i.category == InsightCategory.focusTrend);
      expect(trend.id, 'trend_baseline');
      expect(trend.evidence, contains('Previous week: 0 min'));

      // Weekly reflection insight exists
      final reflection = insights.firstWhere((i) => i.category == InsightCategory.weeklyReflection);
      expect(reflection.applicablePeriod, 'Past 7 Days');
    });

    test('Rule C: Generates overdue task carryover insight with actionable evidence', () {
      final yesterday = fixedNow.subtract(const Duration(days: 1));
      final overdueTask = AppTask(
        id: 't1',
        title: 'Submit Paper Draft',
        status: 'pending',
        dueDate: yesterday,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      final analytics = analyticsService.calculate(
        sessions: [],
        projects: [],
        tasks: [overdueTask],
        referenceNow: fixedNow,
      );

      final insights = engine.generateInsights(
        sessions: [],
        projects: [],
        tasks: [overdueTask],
        goals: [],
        analytics: analytics,
        referenceNow: fixedNow,
      );

      final carryover = insights.firstWhere((i) => i.category == InsightCategory.taskCarryover);
      expect(carryover.severity, InsightSeverity.warning);
      expect(carryover.evidence, contains('Submit Paper Draft'));
      expect(carryover.suggestedActionRoute, '/tasks');
    });

    test('Rule D: Identifies unattended projects with pending tasks but zero focus sessions', () {
      final proj = Project(
        id: 'p_neglected',
        name: 'Compiler Design',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      final tasks = [
        AppTask(id: 't1', projectId: 'p_neglected', title: 'Lexer', status: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'u1'),
        AppTask(id: 't2', projectId: 'p_neglected', title: 'Parser', status: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'u1'),
        AppTask(id: 't3', projectId: 'p_neglected', title: 'Code Generator', status: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'u1'),
      ];

      final analytics = analyticsService.calculate(
        sessions: [],
        projects: [proj],
        tasks: tasks,
        referenceNow: fixedNow,
      );

      final insights = engine.generateInsights(
        sessions: [],
        projects: [proj],
        tasks: tasks,
        goals: [],
        analytics: analytics,
        referenceNow: fixedNow,
      );

      final attention = insights.firstWhere((i) => i.category == InsightCategory.projectAttention);
      expect(attention.title, contains('Compiler Design'));
      expect(attention.evidence, contains('3 pending tasks with 0 focus sessions'));
      expect(attention.suggestedActionRoute, '/focus?projectId=p_neglected');
    });

    test('Rule G: Detects goals approaching deadline with low progress', () {
      final in3Days = fixedNow.add(const Duration(days: 3));
      final urgentGoal = Goal(
        id: 'g1',
        title: 'Complete Dissertation Chapter 4',
        targetValue: 100.0,
        currentValue: 30.0, // 30% progress (< 50%)
        deadline: in3Days,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      final analytics = analyticsService.calculate(
        sessions: [],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      final insights = engine.generateInsights(
        sessions: [],
        projects: [],
        tasks: [],
        goals: [urgentGoal],
        analytics: analytics,
        referenceNow: fixedNow,
      );

      final goalInsight = insights.firstWhere((i) => i.category == InsightCategory.goalProgress);
      expect(goalInsight.severity, InsightSeverity.warning);
      expect(goalInsight.title, contains('Complete Dissertation Chapter 4'));
      expect(goalInsight.evidence, contains('30% achieved with 3 days remaining'));
    });

    test('Rule A: Detects high consistency when 4 or more active days exist in past 7 days', () {
      final sessions = List.generate(4, (i) {
        final d = fixedNow.subtract(Duration(days: i));
        return FocusSession(
          id: 's_$i',
          userId: 'u1',
          startTime: d,
          plannedDuration: 1500,
          actualDuration: 1500,
          status: FocusSessionStatus.completed,
          createdAt: d,
        );
      });

      final analytics = analyticsService.calculate(
        sessions: sessions,
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      final insights = engine.generateInsights(
        sessions: sessions,
        projects: [],
        tasks: [],
        goals: [],
        analytics: analytics,
        referenceNow: fixedNow,
      );

      final consistency = insights.firstWhere((i) => i.category == InsightCategory.consistency);
      expect(consistency.id, 'consistency_strong');
      expect(consistency.severity, InsightSeverity.positive);
    });
  });
}
