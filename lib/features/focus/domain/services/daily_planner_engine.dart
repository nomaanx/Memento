import 'package:memento/features/focus/domain/entities/daily_plan.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

class DailyPlannerEngine {
  const DailyPlannerEngine();

  DailyPlan generatePlan({
    required List<AppTask> tasks,
    int availableMinutes = 120,
    Set<String> dismissedTaskIds = const {},
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final in3Days = todayStart.add(const Duration(days: 3));
    final in7Days = todayStart.add(const Duration(days: 7));

    // Exclude completed and dismissed tasks
    final pendingTasks = tasks.where((t) {
      return t.status != 'completed' && !dismissedTaskIds.contains(t.id);
    }).toList();

    if (pendingTasks.isEmpty) {
      return DailyPlan.empty(availableMinutes);
    }

    final scoredItems = <PlannedTaskItem>[];

    for (final task in pendingTasks) {
      int score = 0;
      final factors = <String>[];
      bool isOverdue = false;
      bool isDueToday = false;
      String primaryReason = 'Standard priority task';

      // 1. Due Date Proximity Scoring
      if (task.dueDate != null) {
        final dueDateOnly = DateTime(
          task.dueDate!.year,
          task.dueDate!.month,
          task.dueDate!.day,
        );

        if (dueDateOnly.isBefore(todayStart)) {
          isOverdue = true;
          final daysOverdue = todayStart.difference(dueDateOnly).inDays;
          score += 50;
          final factor = 'Overdue by $daysOverdue day${daysOverdue > 1 ? 's' : ''} (+50 pts)';
          factors.add(factor);
          primaryReason = 'Overdue by $daysOverdue day${daysOverdue > 1 ? 's' : ''}';
        } else if (dueDateOnly.isAtSameMomentAs(todayStart)) {
          isDueToday = true;
          score += 40;
          factors.add('Due today (+40 pts)');
          primaryReason = 'Due today';
        } else if (dueDateOnly.isBefore(in3Days)) {
          score += 25;
          factors.add('Due within 3 days (+25 pts)');
          if (primaryReason == 'Standard priority task') {
            primaryReason = 'Upcoming deadline';
          }
        } else if (dueDateOnly.isBefore(in7Days)) {
          score += 10;
          factors.add('Due this week (+10 pts)');
          if (primaryReason == 'Standard priority task') {
            primaryReason = 'Due this week';
          }
        }
      }

      // 2. Explicit Priority Scoring
      final p = (task.priority ?? 'medium').toLowerCase();
      if (p == 'high') {
        score += 30;
        factors.add('High priority (+30 pts)');
        if (primaryReason == 'Standard priority task') {
          primaryReason = 'High priority';
        }
      } else if (p == 'medium') {
        score += 20;
        factors.add('Medium priority (+20 pts)');
      } else {
        score += 10;
        factors.add('Low priority (+10 pts)');
      }

      // 3. Project association
      if (task.projectId != null && task.projectId!.isNotEmpty) {
        score += 5;
        factors.add('Active project link (+5 pts)');
      }

      // Standard fallback estimate (30 minutes)
      const defaultMinutes = 30;

      scoredItems.add(PlannedTaskItem(
        task: task,
        score: score,
        primaryReason: primaryReason,
        scoreFactors: factors,
        estimatedMinutes: defaultMinutes,
        isDefaultEstimate: true,
        isOverdue: isOverdue,
        isDueToday: isDueToday,
      ));
    }

    // Deterministic Sort & Tie-Breaking:
    // 1. Higher score first
    // 2. Earliest due date first
    // 3. Older creation date first
    scoredItems.sort((a, b) {
      if (a.score != b.score) {
        return b.score.compareTo(a.score);
      }
      if (a.task.dueDate != null && b.task.dueDate != null) {
        final cmp = a.task.dueDate!.compareTo(b.task.dueDate!);
        if (cmp != 0) return cmp;
      } else if (a.task.dueDate != null) {
        return -1;
      } else if (b.task.dueDate != null) {
        return 1;
      }
      return a.task.createdAt.compareTo(b.task.createdAt);
    });

    // Select tasks that fit within availableMinutes budget (or at least top 3-5)
    int cumulativeMinutes = 0;
    final recommended = <PlannedTaskItem>[];

    for (final item in scoredItems) {
      if (cumulativeMinutes + item.estimatedMinutes <= availableMinutes || recommended.length < 3) {
        recommended.add(item);
        cumulativeMinutes += item.estimatedMinutes;
      }
    }

    final exceeds = cumulativeMinutes > availableMinutes;
    final summary = 'Prioritized ${recommended.length} tasks totaling ~$cumulativeMinutes mins against your $availableMinutes min budget.';

    return DailyPlan(
      recommendedTasks: recommended,
      totalEstimatedMinutes: cumulativeMinutes,
      availableMinutes: availableMinutes,
      exceedsAvailableTime: exceeds,
      pendingTaskCount: pendingTasks.length,
      planSummary: summary,
    );
  }
}
