import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/theme/app_theme.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/tasks/presentation/screens/tasks_screen.dart';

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

void main() {
  testWidgets('Reproduce layout on TasksScreen with small viewport and priority High', (tester) async {
    final task = AppTask(
      id: 'task-1',
      title: 'Implement Linear Regression from scratch with gradient descent',
      priority: 'High',
      status: 'pending',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      userId: 'test-user',
    );

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Test on small screen 320x640 and standard screen 360x800
    for (final size in [const Size(320, 640), const Size(360, 800), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tasksProvider.overrideWith(() => MockTasksNotifier([task])),
            projectsProvider.overrideWith(() => MockProjectsNotifier([])),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TasksScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('High'), findsWidgets);
      expect(find.text('Implement Linear Regression from scratch with gradient descent'), findsOneWidget);
    }
  });
}

