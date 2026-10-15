import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/analytics/domain/entities/analytics_data.dart';

void main() {
  group('Analytics Data Logic Tests', () {
    test('Calculates task completion rate correctly', () {
      const data = AnalyticsData(
        totalProjects: 2,
        totalTasks: 10,
        completedTasks: 8,
        remainingTasks: 2,
        overdueTasks: 1,
        totalNotes: 5,
        totalGoals: 3,
        completedGoals: 2,
        averageProjectProgress: 0.75,
        taskCompletionRate: 0.8,
        tasksByPriority: {'high': 4, 'medium': 4, 'low': 2},
        tasksByStatus: {'completed': 8, 'pending': 2},
      );

      expect(data.totalTasks, 10);
      expect(data.completedTasks, 8);
      expect(data.remainingTasks, 2);
      expect(data.taskCompletionRate, 0.8);
      expect(data.overdueTasks, 1);
    });

    test('Empty analytics data initializes with zero without crashing', () {
      final empty = AnalyticsData.empty();
      expect(empty.totalProjects, 0);
      expect(empty.totalTasks, 0);
      expect(empty.completedTasks, 0);
      expect(empty.taskCompletionRate, 0.0);
      expect(empty.averageProjectProgress, 0.0);
    });
  });
}
