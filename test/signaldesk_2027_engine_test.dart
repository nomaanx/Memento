import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/discipline/routine_engine.dart';
import 'package:memento/features/planning/domain/annual_2027_plan.dart';

void main() {
  group('Annual2027PlanRepository', () {
    test('generates all 12 months with January 2027 reconciled to 286h', () {
      final months = Annual2027PlanRepository.buildInitial12Months();
      expect(months.length, 12);
      final jan = months.first;
      expect(jan.monthKey, '2027-01');
      expect(jan.workingDays, 26);
      expect(jan.recoverySundays, 5);
      expect(jan.availableCapacityHours, 286.0);
      expect(jan.allocatedHours, 286.0);
      expect(jan.remainingCapacity, 0.0);
      expect(jan.isOverAllocated, isFalse);
    });
  });

  group('RoutineEngine', () {
    final now = DateTime(2027, 1, 5, 10, 0);
    final tasks = [
      RoutineTaskItem(
        id: 't1',
        title: 'Wake up',
        category: RoutineCategory.health,
        scheduledStart: DateTime(2027, 1, 5, 5, 0),
        deadline: DateTime(2027, 1, 5, 5, 30),
        priority: RoutinePriority.high,
      ),
      RoutineTaskItem(
        id: 't2',
        title: 'Vela review',
        category: RoutineCategory.vela,
        scheduledStart: DateTime(2027, 1, 5, 8, 0),
        deadline: DateTime(2027, 1, 5, 9, 0),
        priority: RoutinePriority.medium,
      ),
      RoutineTaskItem(
        id: 't3',
        title: 'Reading',
        category: RoutineCategory.personal,
        scheduledStart: DateTime(2027, 1, 5, 9, 0),
        deadline: DateTime(2027, 1, 5, 9, 30),
        priority: RoutinePriority.low,
      ),
    ];

    test('evaluates deadlines and prevents duplicate penalties', () {
      final penalized = <String>{};
      final first = RoutineEngine.evaluateDeadlines(
        tasks: tasks,
        now: now,
        alreadyPenalizedTaskIds: penalized,
      );
      expect(first.newPenalties.length, 3);
      expect(
        RoutineEngine.calculateEffectiveInstagramAllowance(
          baseLimitMinutes: 45,
          penalties: first.newPenalties,
        ),
        27, // 45 - (10 + 5 + 3)
      );

      final second = RoutineEngine.evaluateDeadlines(
        tasks: first.updatedTasks,
        now: now.add(const Duration(minutes: 5)),
        alreadyPenalizedTaskIds: penalized,
      );
      expect(second.newPenalties, isEmpty);
    });

    test('streak preserves recovery Sundays and fails on missed high-priority', () {
      expect(
        RoutineEngine.isSuccessfulStreakDay(
          tasks: [tasks.first.copyWith(state: RoutineTaskState.missed)],
          isRecoverySunday: true,
        ),
        isTrue,
      );
      expect(
        RoutineEngine.isSuccessfulStreakDay(
          tasks: [tasks.first.copyWith(state: RoutineTaskState.missed)],
          isRecoverySunday: false,
        ),
        isFalse,
      );
    });
  });
}
