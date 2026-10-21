import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/repositories/focus_session_repository.dart';
import 'package:memento/features/focus/data/datasources/focus_session_local_data_source.dart';

class FocusSessionRepositoryImpl implements FocusSessionRepository {
  final FocusSessionLocalDataSource _localDataSource;

  FocusSessionRepositoryImpl(this._localDataSource);

  @override
  Future<List<FocusSession>> getSessions(String userId) {
    return _localDataSource.getSessions(userId);
  }

  @override
  Future<List<FocusSession>> getSessionsByTask(String taskId) {
    return _localDataSource.getSessionsByTask(taskId);
  }

  @override
  Future<List<FocusSession>> getSessionsByProject(String projectId) {
    return _localDataSource.getSessionsByProject(projectId);
  }

  @override
  Future<List<FocusSession>> getRecentSessions(String userId, {int limit = 20}) {
    return _localDataSource.getRecentSessions(userId, limit: limit);
  }

  @override
  Future<List<FocusSession>> getSessionsInDateRange(
    String userId,
    DateTime start,
    DateTime end,
  ) {
    return _localDataSource.getSessionsInDateRange(userId, start, end);
  }

  @override
  Future<FocusSession?> getSessionById(String id) {
    return _localDataSource.getSessionById(id);
  }

  @override
  Future<FocusSession?> getActiveSession(String userId) {
    return _localDataSource.getActiveSession(userId);
  }

  @override
  Future<void> createSession(FocusSession session) {
    return _localDataSource.createSession(session);
  }

  @override
  Future<void> updateSession(FocusSession session) {
    return _localDataSource.updateSession(session);
  }

  @override
  Future<void> deleteSession(String id) {
    return _localDataSource.deleteSession(id);
  }
}
