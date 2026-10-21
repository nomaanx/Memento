import 'package:memento/features/focus/domain/entities/focus_session.dart';

abstract class FocusSessionRepository {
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
