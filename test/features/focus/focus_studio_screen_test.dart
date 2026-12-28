import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/theme/app_theme.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/repositories/focus_session_repository.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/focus/presentation/screens/focus_studio_screen.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

class MockFocusRepository implements FocusSessionRepository {
  final List<FocusSession> sessions = [];

  @override
  Future<void> createSession(FocusSession session) async => sessions.add(session);

  @override
  Future<void> deleteSession(String id) async => sessions.removeWhere((s) => s.id == id);

  @override
  Future<FocusSession?> getActiveSession(String userId) async => null;

  @override
  Future<List<FocusSession>> getRecentSessions(String userId, {int limit = 20}) async => sessions;

  @override
  Future<FocusSession?> getSessionById(String id) async => null;

  @override
  Future<List<FocusSession>> getSessions(String userId) async => sessions;

  @override
  Future<List<FocusSession>> getSessionsByProject(String projectId) async => [];

  @override
  Future<List<FocusSession>> getSessionsByTask(String taskId) async => [];

  @override
  Future<List<FocusSession>> getSessionsInDateRange(String userId, DateTime start, DateTime end) async => [];

  @override
  Future<void> updateSession(FocusSession session) async {}
}

void main() {
  group('FocusStudioScreen Widget Tests', () {
    late MockFocusRepository mockRepo;

    setUp(() {
      mockRepo = MockFocusRepository();
    });

    Widget createTestWidget({ThemeMode themeMode = ThemeMode.light}) {
      return ProviderScope(
        overrides: [
          focusSessionRepositoryProvider.overrideWithValue(mockRepo),
          currentUserIdProvider.overrideWithValue('widget_user'),
          tasksProvider.overrideWith(() => MockTasksNotifier([])),
          projectsProvider.overrideWith(() => MockProjectsNotifier([])),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const FocusStudioScreen(),
        ),
      );
    }

    testWidgets('Renders Focus Studio with timer dial and duration chips in Light mode', (tester) async {
      await tester.pumpWidget(createTestWidget(themeMode: ThemeMode.light));
      await tester.pumpAndSettle();

      expect(find.text('Focus Studio'), findsOneWidget);
      expect(find.text('READY TO FOCUS'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('25 min'), findsOneWidget);
      expect(find.text('45 min'), findsOneWidget);
      expect(find.text('60 min'), findsOneWidget);
      expect(find.text('Start Focus Session'), findsOneWidget);
      expect(find.text('RECENT SESSIONS'), findsOneWidget);
    });

    testWidgets('Renders Focus Studio without overflow in Dark mode', (tester) async {
      await tester.pumpWidget(createTestWidget(themeMode: ThemeMode.dark));
      await tester.pumpAndSettle();

      expect(find.text('Focus Studio'), findsOneWidget);
      expect(find.text('25:00'), findsOneWidget);
      expect(find.text('Start Focus Session'), findsOneWidget);
    });

    testWidgets('Selecting 45 min chip updates remaining time to 45:00', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Tap 45 min chip
      await tester.tap(find.text('45 min'));
      await tester.pumpAndSettle();

      expect(find.text('45:00'), findsOneWidget);
    });
  });
}

class MockTasksNotifier extends TasksNotifier {
  final List<AppTask> _tasks;
  MockTasksNotifier(this._tasks);

  @override
  Future<List<AppTask>> build() async => _tasks;
}

class MockProjectsNotifier extends ProjectsNotifier {
  final List<Project> _projects;
  MockProjectsNotifier(this._projects);

  @override
  Future<List<Project>> build() async => _projects;
}
