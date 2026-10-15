import '../../domain/entities/goal.dart';
import '../../domain/repositories/goal_repository.dart';
import '../datasources/goal_local_data_source.dart';

class GoalRepositoryImpl implements GoalRepository {
  final GoalLocalDataSource _localDataSource;

  GoalRepositoryImpl(this._localDataSource);

  @override
  Future<List<Goal>> getGoals(String userId) async {
    return _localDataSource.getGoals(userId);
  }

  @override
  Future<Goal?> getGoalById(String id) async {
    return _localDataSource.getGoalById(id);
  }

  @override
  Future<void> createGoal(Goal goal) async {
    return _localDataSource.createGoal(goal);
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    return _localDataSource.updateGoal(goal);
  }

  @override
  Future<void> deleteGoal(String id) async {
    return _localDataSource.deleteGoal(id);
  }
}
