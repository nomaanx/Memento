import '../entities/goal.dart';

abstract class GoalRepository {
  Future<List<Goal>> getGoals(String userId);
  Future<Goal?> getGoalById(String id);
  Future<void> createGoal(Goal goal);
  Future<void> updateGoal(Goal goal);
  Future<void> deleteGoal(String id);
}
