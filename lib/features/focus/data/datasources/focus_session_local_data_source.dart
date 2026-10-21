import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';

abstract class FocusSessionLocalDataSource {
  Future<List<FocusSession>> getSessions(String userId);
  Future<List<FocusSession>> getSessionsByTask(String taskId);
  Future<List<FocusSession>> getSessionsByProject(String projectId);
  Future<List<FocusSession>> getRecentSessions(String userId, {int limit = 20});
  Future<List<FocusSession>> getSessionsInDateRange(
    String userId,
    DateTime start,
    DateTime end,
  );
  Future<FocusSession?> getSessionById(String id);
  Future<FocusSession?> getActiveSession(String userId);
  Future<void> createSession(FocusSession session);
  Future<void> updateSession(FocusSession session);
  Future<void> deleteSession(String id);
}

class FocusSessionLocalDataSourceImpl implements FocusSessionLocalDataSource {
  final DatabaseHelper _dbHelper;

  FocusSessionLocalDataSourceImpl(this._dbHelper);

  @override
  Future<List<FocusSession>> getSessions(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'startTime DESC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsByTask(String taskId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'taskId = ?',
      whereArgs: [taskId],
      orderBy: 'startTime DESC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsByProject(String projectId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'projectId = ?',
      whereArgs: [projectId],
      orderBy: 'startTime DESC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  @override
  Future<List<FocusSession>> getRecentSessions(String userId, {int limit = 20}) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'startTime DESC',
      limit: limit,
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  @override
  Future<List<FocusSession>> getSessionsInDateRange(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbHelper.database;
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'userId = ? AND startTime >= ? AND startTime <= ?',
      whereArgs: [userId, startMs, endMs],
      orderBy: 'startTime ASC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  @override
  Future<FocusSession?> getSessionById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return FocusSession.fromMap(maps.first);
  }

  @override
  Future<FocusSession?> getActiveSession(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'focus_sessions',
      where: 'userId = ? AND (status = ? OR status = ?)',
      whereArgs: [userId, 'running', 'paused'],
      orderBy: 'startTime DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return FocusSession.fromMap(maps.first);
  }

  @override
  Future<void> createSession(FocusSession session) async {
    final db = await _dbHelper.database;
    await db.insert('focus_sessions', session.toMap());
  }

  @override
  Future<void> updateSession(FocusSession session) async {
    final db = await _dbHelper.database;
    await db.update(
      'focus_sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  @override
  Future<void> deleteSession(String id) async {
    final db = await _dbHelper.database;
    await db.delete('focus_sessions', where: 'id = ?', whereArgs: [id]);
  }
}
