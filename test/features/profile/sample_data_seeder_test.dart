import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import 'package:memento/features/goals/domain/repositories/goal_repository.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/projects/domain/repositories/project_repository.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/repositories/task_repository.dart';
import 'package:memento/features/notes/data/repositories/note_repository.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';
import 'package:memento/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:memento/features/profile/data/services/sample_data_seeder_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}
class MockUser extends Mock implements User {}

class FakeGoalRepo implements GoalRepository {
  final Map<String, Goal> items = {};
  @override
  Future<List<Goal>> getGoals(String userId) async => items.values.toList();
  @override
  Future<Goal?> getGoalById(String id) async => items[id];
  @override
  Future<void> createGoal(Goal goal) async => items[goal.id] = goal;
  @override
  Future<void> updateGoal(Goal goal) async => items[goal.id] = goal;
  @override
  Future<void> deleteGoal(String id) async => items.remove(id);
}

class FakeProjectRepo implements ProjectRepository {
  final Map<String, Project> items = {};
  @override
  Future<List<Project>> getProjects(String userId) async => items.values.toList();
  @override
  Future<Project?> getProjectById(String id) async => items[id];
  @override
  Future<void> createProject(Project project) async => items[project.id] = project;
  @override
  Future<void> updateProject(Project project) async => items[project.id] = project;
  @override
  Future<void> deleteProject(String id) async => items.remove(id);
}

class FakeTaskRepo implements TaskRepository {
  final Map<String, AppTask> items = {};
  @override
  Future<List<AppTask>> getTasks(String userId) async => items.values.toList();
  @override
  Future<List<AppTask>> getTasksByProject(String projectId) async =>
      items.values.where((t) => t.projectId == projectId).toList();
  @override
  Future<AppTask?> getTaskById(String id) async => items[id];
  @override
  Future<void> createTask(AppTask task) async => items[task.id] = task;
  @override
  Future<void> updateTask(AppTask task) async => items[task.id] = task;
  @override
  Future<void> deleteTask(String id) async => items.remove(id);
}

class FakeNoteRepo implements NoteRepository {
  final Map<String, Note> items = {};
  @override
  Future<List<Note>> getNotes(String userId) async => items.values.toList();
  @override
  Future<Note?> getNoteById(String id) async => items[id];
  @override
  Future<void> createNote(Note note) async => items[note.id] = note;
  @override
  Future<void> updateNote(Note note) async => items[note.id] = note;
  @override
  Future<void> deleteNote(String id) async => items.remove(id);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCalendarRepo implements CalendarRepository {
  final Map<String, CalendarEvent> items = {};
  @override
  Future<List<CalendarEvent>> getEvents(String userId) async => items.values.toList();
  @override
  Future<CalendarEvent?> getEventById(String id) async => items[id];
  @override
  Future<void> createEvent(CalendarEvent event) async => items[event.id] = event;
  @override
  Future<void> updateEvent(CalendarEvent event) async => items[event.id] = event;
  @override
  Future<void> deleteEvent(String id) async => items.remove(id);
}

void main() {
  late MockFirebaseAuth mockAuth;
  late MockUser mockUser;
  late FakeGoalRepo goalRepo;
  late FakeProjectRepo projectRepo;
  late FakeTaskRepo taskRepo;
  late FakeNoteRepo noteRepo;
  late FakeCalendarRepo calendarRepo;
  late SampleDataSeederService service;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    mockUser = MockUser();
    goalRepo = FakeGoalRepo();
    projectRepo = FakeProjectRepo();
    taskRepo = FakeTaskRepo();
    noteRepo = FakeNoteRepo();
    calendarRepo = FakeCalendarRepo();

    service = SampleDataSeederService(
      auth: mockAuth,
      goalRepo: goalRepo,
      projectRepo: projectRepo,
      taskRepo: taskRepo,
      noteRepo: noteRepo,
      calendarRepo: calendarRepo,
    );
  });

  group('SampleDataSeederService Target Account Security & Deduplication', () {
    test('Aborts seeding if no authenticated session is present', () async {
      when(() => mockAuth.currentUser).thenReturn(null);

      final result = await service.seedSampleData();
      expect(result.success, isFalse);
      expect(result.message, contains('No authenticated user session found'));
      expect(result.totalRecordsCreated, 0);
    });

    test('Aborts seeding if authenticated email does not match target account', () async {
      when(() => mockAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.email).thenReturn('unauthorized_user@example.com');
      when(() => mockUser.uid).thenReturn('stranger_uid');

      final result = await service.seedSampleData();
      expect(result.success, isFalse);
      expect(result.message, contains('safely aborted to protect existing data'));
      expect(result.totalRecordsCreated, 0);
    });

    test('Seeds complete coherent dataset when authenticated user is nomanshaikh9487@gmail.com', () async {
      when(() => mockAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.email).thenReturn('nomanshaikh9487@gmail.com');
      when(() => mockUser.uid).thenReturn('verified_noman_uid');

      final result = await service.seedSampleData();
      expect(result.success, isTrue);
      expect(result.goalsCreated, 3);
      expect(result.projectsCreated, 4);
      expect(result.tasksCreated, 8);
      expect(result.eventsCreated, 2);
      expect(result.notesCreated, 3);
      expect(result.totalRecordsCreated, 20);
      expect(result.skippedDuplicates, 0);

      // Verify repository contents
      expect(goalRepo.items.length, 3);
      expect(projectRepo.items.length, 4);
      expect(taskRepo.items.length, 8);
      expect(calendarRepo.items.length, 2);
      expect(noteRepo.items.length, 3);

      // Verify task-project linking
      final createdTasks = taskRepo.items.values.toList();
      for (final t in createdTasks) {
        expect(t.projectId, isNotNull);
        expect(projectRepo.items.containsKey(t.projectId), isTrue);
      }
    });

    test('Idempotency: Repeated seed execution creates zero duplicates', () async {
      when(() => mockAuth.currentUser).thenReturn(mockUser);
      when(() => mockUser.email).thenReturn('nomanshaikh9487@gmail.com');
      when(() => mockUser.uid).thenReturn('verified_noman_uid');

      // First run
      final result1 = await service.seedSampleData();
      expect(result1.totalRecordsCreated, 20);

      // Second run
      final result2 = await service.seedSampleData();
      expect(result2.success, isTrue);
      expect(result2.totalRecordsCreated, 0);
      expect(result2.skippedDuplicates, 20);

      // Database counts remain unchanged
      expect(goalRepo.items.length, 3);
      expect(projectRepo.items.length, 4);
      expect(taskRepo.items.length, 8);
      expect(calendarRepo.items.length, 2);
      expect(noteRepo.items.length, 3);
    });
  });
}
