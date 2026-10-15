import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import '../../domain/entities/goal.dart';
import '../../domain/repositories/goal_repository.dart';
import '../../data/datasources/goal_local_data_source.dart';
import '../../data/repositories/goal_repository_impl.dart';

final goalLocalDataSourceProvider = Provider<GoalLocalDataSource>((ref) {
  return GoalLocalDataSourceImpl(DatabaseHelper.instance);
});

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  final localDataSource = ref.watch(goalLocalDataSourceProvider);
  return GoalRepositoryImpl(localDataSource);
});

final goalsProvider = AsyncNotifierProvider<GoalsNotifier, List<Goal>>(
  GoalsNotifier.new,
);

class GoalsNotifier extends AsyncNotifier<List<Goal>> {
  GoalRepository get _repository => ref.read(goalRepositoryProvider);
  String get _userId =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? '';

  @override
  FutureOr<List<Goal>> build() async {
    ref.watch(authStateProvider);
    if (_userId.isEmpty) return [];
    return _repository.getGoals(_userId);
  }

  Future<void> loadGoals() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getGoals(_userId));
  }

  Future<void> addGoal(Goal goal) async {
    await _repository.createGoal(goal);
    await loadGoals();
  }

  Future<void> updateGoal(Goal goal) async {
    await _repository.updateGoal(goal);
    await loadGoals();
  }

  Future<void> deleteGoal(String id) async {
    await _repository.deleteGoal(id);
    await loadGoals();
  }
}
