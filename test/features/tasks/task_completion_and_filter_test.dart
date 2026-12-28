import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:memento/features/tasks/data/datasources/task_local_data_source.dart';
import 'package:memento/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';

class MockTaskLocalDataSource extends Mock implements TaskLocalDataSource {}

class FakeTasksNotifier extends TasksNotifier {
  final List<AppTask> initialTasks;
  final List<AppTask> updatedTasks = [];

  FakeTasksNotifier(this.initialTasks);

  @override
  Future<List<AppTask>> build() async => initialTasks;

  @override
  Future<void> updateTask(AppTask task) async {
    updatedTasks.add(task);
    final current = state.value ?? initialTasks;
    state = AsyncValue.data([
      for (final t in current)
        if (t.id == task.id) task else t,
    ]);
  }
}

class FakeProjectsNotifier extends ProjectsNotifier {
  @override
  Future<List<Project>> build() async => const [];
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      AppTask(
        id: 'fallback',
        userId: 'u1',
        title: 'Fallback',
        status: 'pending',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
  });

  group('TaskRepositoryImpl immutable completion', () {
    test('rejects Completed -> Pending transition with StateError', () async {
      final mockDs = MockTaskLocalDataSource();
      final repo = TaskRepositoryImpl(mockDs);
      final completedTask = AppTask(
        id: 't1',
        userId: 'u1',
        title: 'Done Task',
        status: 'completed',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      when(() => mockDs.getTaskById('t1')).thenAnswer((_) async => completedTask);

      await expectLater(
        () => repo.updateTask(completedTask.copyWith(status: 'pending')),
        throwsA(isA<StateError>()),
      );
      verifyNever(() => mockDs.updateTask(any()));
    });
  });

  group('TasksScreen completion confirmation & priority filter', () {
    final now = DateTime(2026, 12, 9);
    final sampleTasks = [
      AppTask(id: '1', userId: 'u1', title: 'Low Task', priority: 'Low', status: 'pending', createdAt: now, updatedAt: now),
      AppTask(id: '2', userId: 'u1', title: 'Medium Task', priority: 'Medium', status: 'pending', createdAt: now, updatedAt: now),
      AppTask(id: '3', userId: 'u1', title: 'High Task', priority: 'High', status: 'pending', createdAt: now, updatedAt: now),
      AppTask(id: '4', userId: 'u1', title: 'Urgent Task', priority: 'Urgent', status: 'pending', createdAt: now, updatedAt: now),
    ];

    testWidgets('Priority filter includes Urgent and filters each priority', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tasksProvider.overrideWith(() => FakeTasksNotifier(sampleTasks)),
            projectsProvider.overrideWith(() => FakeProjectsNotifier()),
          ],
          child: const MaterialApp(home: TasksScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Low Task'), findsOneWidget);
      expect(find.text('Medium Task'), findsOneWidget);
      expect(find.text('High Task'), findsOneWidget);
      expect(find.text('Urgent Task'), findsOneWidget);

      // Select Urgent
      await tester.tap(find.text('All priorities'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Urgent').last);
      await tester.pumpAndSettle();

      expect(find.text('Urgent Task'), findsOneWidget);
      expect(find.text('Low Task'), findsNothing);
      expect(find.text('High Task'), findsNothing);
    });

    testWidgets('Tapping completion circle opens confirmation dialog and Cancel preserves pending', (tester) async {
      final notifier = FakeTasksNotifier([sampleTasks.first]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tasksProvider.overrideWith(() => notifier),
            projectsProvider.overrideWith(() => FakeProjectsNotifier()),
          ],
          child: const MaterialApp(home: TasksScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.radio_button_unchecked));
      await tester.pumpAndSettle();

      expect(find.text('Complete this task?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Confirm Completion'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(notifier.updatedTasks, isEmpty);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
    });

    testWidgets('Confirm Completion marks task completed and disables reopening', (tester) async {
      final notifier = FakeTasksNotifier([sampleTasks.first]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tasksProvider.overrideWith(() => notifier),
            projectsProvider.overrideWith(() => FakeProjectsNotifier()),
          ],
          child: const MaterialApp(home: TasksScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.radio_button_unchecked));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm Completion'));
      await tester.pumpAndSettle();

      expect(notifier.updatedTasks.length, 1);
      expect(notifier.updatedTasks.first.status, 'completed');
      expect(find.text('Task completed successfully.'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // Completed task circle IconButton is disabled (cannot be reopened)
      final completedIconButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.check_circle),
          matching: find.byType(IconButton),
        ),
      );
      expect(completedIconButton.onPressed, isNull);
      expect(notifier.updatedTasks.length, 1);
    });
  });
}
