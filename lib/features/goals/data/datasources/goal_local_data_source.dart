import 'package:memento/core/database/database_helper.dart';
import '../../domain/entities/goal.dart';

abstract class GoalLocalDataSource {
  Future<List<Goal>> getGoals(String userId);
  Future<Goal?> getGoalById(String id);
  Future<void> createGoal(Goal goal);
  Future<void> updateGoal(Goal goal);
  Future<void> deleteGoal(String id);
}

class GoalLocalDataSourceImpl implements GoalLocalDataSource {
  final DatabaseHelper _dbHelper;

  GoalLocalDataSourceImpl(this._dbHelper);

  @override
  Future<List<Goal>> getGoals(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'goals',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );
    return maps.map((m) => Goal.fromMap(m)).toList();
  }

  @override
  Future<Goal?> getGoalById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'goals',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Goal.fromMap(maps.first);
  }

  @override
  Future<void> createGoal(Goal goal) async {
    final db = await _dbHelper.database;
    await db.insert('goals', goal.toMap());
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    final db = await _dbHelper.database;
    await db.update(
      'goals',
      {
        'title': goal.title,
        'description': goal.description,
        'targetValue': goal.targetValue,
        'currentValue': goal.currentValue,
        'unit': goal.unit,
        'startDate': goal.startDate?.millisecondsSinceEpoch,
        'deadline': goal.deadline?.millisecondsSinceEpoch,
        'status': goal.status,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    final db = await _dbHelper.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }
}
