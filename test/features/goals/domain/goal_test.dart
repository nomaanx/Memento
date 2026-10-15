import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';

void main() {
  group('Goal Entity Tests', () {
    test('Calculates progress percentage correctly', () {
      final goal = Goal(
        id: 'g1',
        title: 'Complete 10 Lessons',
        targetValue: 10.0,
        currentValue: 5.0,
        unit: 'lessons',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      expect(goal.progressPercentage, 0.5);
      expect(goal.isCompleted, false);
    });

    test('Clamps progress percentage to 1.0 when currentValue exceeds targetValue', () {
      final goal = Goal(
        id: 'g2',
        title: 'Run 5km',
        targetValue: 5.0,
        currentValue: 7.5,
        unit: 'km',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      expect(goal.progressPercentage, 1.0);
      expect(goal.isCompleted, true);
    });

    test('Handles zero targetValue gracefully without division by zero', () {
      final goal = Goal(
        id: 'g3',
        title: 'Zero Target Goal',
        targetValue: 0.0,
        currentValue: 0.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      expect(goal.progressPercentage, 0.0);
    });

    test('Serializes to map and deserializes from map accurately', () {
      final now = DateTime.now();
      final goal = Goal(
        id: 'g4',
        title: 'Finish Semester Project',
        description: 'Complete all modules and pass viva',
        targetValue: 100.0,
        currentValue: 85.0,
        unit: '%',
        deadline: now.add(const Duration(days: 7)),
        status: 'active',
        createdAt: now,
        updatedAt: now,
        userId: 'u123',
      );

      final map = goal.toMap();
      final fromMap = Goal.fromMap(map);

      expect(fromMap.id, goal.id);
      expect(fromMap.title, goal.title);
      expect(fromMap.description, goal.description);
      expect(fromMap.targetValue, goal.targetValue);
      expect(fromMap.currentValue, goal.currentValue);
      expect(fromMap.unit, goal.unit);
      expect(fromMap.status, goal.status);
      expect(fromMap.userId, goal.userId);
    });
  });
}
