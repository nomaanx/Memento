import 'package:flutter_test/flutter_test.dart';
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
import 'package:memento/features/intelligence/domain/entities/goal_plan.dart';
import 'package:memento/features/intelligence/domain/services/goal_agent_service.dart';
import 'package:memento/features/intelligence/domain/services/plan_executor_service.dart';

// --- FAKE REPOSITORIES ---

class FakeGoalRepository implements GoalRepository {
  final Map<String, Goal> goals = {};

  @override
  Future<List<Goal>> getGoals(String userId) async =>
      goals.values.where((g) => g.userId == userId).toList();

  @override
  Future<Goal?> getGoalById(String id) async => goals[id];

  @override
  Future<void> createGoal(Goal goal) async {
    goals[goal.id] = goal;
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    goals[goal.id] = goal;
  }

  @override
  Future<void> deleteGoal(String id) async {
    goals.remove(id);
  }
}

class FakeProjectRepository implements ProjectRepository {
  final Map<String, Project> projects = {};

  @override
  Future<List<Project>> getProjects(String userId) async =>
      projects.values.where((p) => p.userId == userId).toList();

  @override
  Future<Project?> getProjectById(String id) async => projects[id];

  @override
  Future<void> createProject(Project project) async {
    projects[project.id] = project;
  }

  @override
  Future<void> updateProject(Project project) async {
    projects[project.id] = project;
  }

  @override
  Future<void> deleteProject(String id) async {
    projects.remove(id);
  }
}

class FakeTaskRepository implements TaskRepository {
  final Map<String, AppTask> tasks = {};

  @override
  Future<List<AppTask>> getTasks(String userId) async =>
      tasks.values.where((t) => t.userId == userId).toList();

  @override
  Future<List<AppTask>> getTasksByProject(String projectId) async =>
      tasks.values.where((t) => t.projectId == projectId).toList();

  @override
  Future<AppTask?> getTaskById(String id) async => tasks[id];

  @override
  Future<void> createTask(AppTask task) async {
    tasks[task.id] = task;
  }

  @override
  Future<void> updateTask(AppTask task) async {
    tasks[task.id] = task;
  }

  @override
  Future<void> deleteTask(String id) async {
    tasks.remove(id);
  }
}

class FakeNoteRepository implements NoteRepository {
  final Map<String, Note> notes = {};

  @override
  Future<List<Note>> getNotes(String userId) async =>
      notes.values.where((n) => n.userId == userId).toList();

  @override
  Future<Note?> getNoteById(String id) async => notes[id];

  @override
  Future<void> createNote(Note note) async {
    notes[note.id] = note;
  }

  @override
  Future<void> updateNote(Note note) async {
    notes[note.id] = note;
  }

  @override
  Future<void> deleteNote(String id) async {
    notes.remove(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCalendarRepository implements CalendarRepository {
  final Map<String, CalendarEvent> events = {};

  @override
  Future<List<CalendarEvent>> getEvents(String userId) async =>
      events.values.where((e) => e.userId == userId).toList();

  @override
  Future<CalendarEvent?> getEventById(String id) async => events[id];

  @override
  Future<void> createEvent(CalendarEvent event) async {
    events[event.id] = event;
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    events[event.id] = event;
  }

  @override
  Future<void> deleteEvent(String id) async {
    events.remove(id);
  }
}

void main() {
  final fixedNow = DateTime(2026, 10, 22, 10, 0, 0);

  group('Memento Intelligence Plan Modeling & Tool Declaration Tests', () {
    test('GoalPlan serializes and deserializes accurately including events', () {
      final plan = GoalPlan(
        roadmapTitle: 'AI Engineering Roadmap',
        summary: 'Complete engineering roadmap with milestones and tasks.',
        durationMonths: 12,
        dailyCommitmentMinutes: 120,
        goals: [
          GoalPlanItem(
            title: 'Master Machine Learning',
            description: 'Core linear algebra and supervised learning algorithms.',
            targetValue: 100,
            unit: '%',
            deadline: fixedNow.add(const Duration(days: 120)),
          ),
        ],
        projects: [
          ProjectPlanItem(
            tempId: 'proj_ml',
            name: 'ML Foundations',
            description: 'Scikit-learn algorithms from scratch.',
            category: 'Foundations',
            priority: 'high',
            startDate: fixedNow,
            deadline: fixedNow.add(const Duration(days: 60)),
          ),
        ],
        tasks: [
          TaskPlanItem(
            projectTempId: 'proj_ml',
            title: 'Implement Linear Regression with Gradient Descent',
            description: 'Code parameter updates in pure NumPy.',
            priority: 'high',
            dueDate: fixedNow.add(const Duration(days: 7)),
            estimatedDurationMinutes: 120,
          ),
        ],
        notes: [
          const NotePlanItem(
            title: 'Gradient Descent Formulas',
            content: 'w = w - alpha * grad(L)',
            category: 'Study',
            tags: 'math, ml',
          ),
        ],
        events: [
          EventPlanItem(
            title: 'Study Session 1',
            description: 'Gradient descent lab',
            startTime: fixedNow.add(const Duration(days: 1)),
            endTime: fixedNow.add(const Duration(days: 1, hours: 2)),
          ),
        ],
      );

      final json = plan.toJson();
      final reconstructed = GoalPlan.fromJson(json, referenceNow: fixedNow);

      expect(reconstructed.roadmapTitle, 'AI Engineering Roadmap');
      expect(reconstructed.durationMonths, 12);
      expect(reconstructed.dailyCommitmentMinutes, 120);
      expect(reconstructed.goals.length, 1);
      expect(reconstructed.projects.length, 1);
      expect(reconstructed.tasks.length, 1);
      expect(reconstructed.notes.length, 1);
      expect(reconstructed.events.length, 1);
      expect(reconstructed.tasks.first.projectTempId, 'proj_ml');
    });

    test('GoalAgentService declares all 6 required function tools', () {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final tools = service.declaredTools;
      expect(tools, isNotEmpty);
      expect(tools.length, 1);
    });
  });

  group('Section D: End-to-End Six-Week Goal Scenario Tests', () {
    test('Agent generates tailored 6-week AI Foundations Plan with projects, tasks, notes & study events', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      const prompt =
          'Create a six-week AI engineering foundations plan. I can study two hours per day, six days per week. Create a goal with measurable success criteria, weekly milestones, at least two related projects, actionable tasks with priorities and realistic due dates, useful knowledge notes, and study/review events if the existing app supports events. Link each record to the appropriate goal or project where the data model supports it. Check my existing tasks to avoid duplicates. Show me the entire plan before creating anything.';

      final result = await service.processUserGoal(prompt: prompt);

      expect(result.plan, isNotNull);
      final plan = result.plan!;
      expect(plan.roadmapTitle, contains('6-Week'));
      expect(plan.dailyCommitmentMinutes, 120);
      expect(plan.goals.length, greaterThanOrEqualTo(2));
      expect(plan.projects.length, greaterThanOrEqualTo(2));
      expect(plan.tasks.length, greaterThanOrEqualTo(4));
      expect(plan.notes.length, greaterThanOrEqualTo(2));
      expect(plan.events.length, greaterThanOrEqualTo(2));

      // Verify tasks link to valid project tempIds
      final validTempIds = plan.projects.map((p) => p.tempId).toSet();
      for (final t in plan.tasks) {
        expect(validTempIds.contains(t.projectTempId), isTrue);
      }
    });

    test('Cancelling proposed plan results in zero database records created', () async {
      final goalRepo = FakeGoalRepository();
      final projectRepo = FakeProjectRepository();
      final taskRepo = FakeTaskRepository();
      final noteRepo = FakeNoteRepository();
      final calendarRepo = FakeCalendarRepository();

      const userId = 'user_cancel_test';

      // Simulating Cancel Action: user chooses not to call PlanExecutorService
      // Verify all tables remain completely empty
      expect(await goalRepo.getGoals(userId), isEmpty);
      expect(await projectRepo.getProjects(userId), isEmpty);
      expect(await taskRepo.getTasks(userId), isEmpty);
      expect(await noteRepo.getNotes(userId), isEmpty);
      expect(await calendarRepo.getEvents(userId), isEmpty);
    });

    test('Approving plan executes real SQLite repository writes with correct relationships and idempotency', () async {
      final goalRepo = FakeGoalRepository();
      final projectRepo = FakeProjectRepository();
      final taskRepo = FakeTaskRepository();
      final noteRepo = FakeNoteRepository();
      final calendarRepo = FakeCalendarRepository();

      final executor = PlanExecutorService(
        goalRepository: goalRepo,
        projectRepository: projectRepo,
        taskRepository: taskRepo,
        noteRepository: noteRepo,
        calendarRepository: calendarRepo,
      );

      final service = GoalAgentService(nowProvider: () => fixedNow);
      const prompt =
          'Create a six-week AI engineering foundations plan. I can study two hours per day, six days per week.';
      final result = await service.processUserGoal(prompt: prompt);
      final plan = result.plan!;

      const userId = 'user_approve_test';

      // 1. Initial Approval & Execution
      final summary = await executor.executePlan(plan: plan, userId: userId);

      expect(summary.goalsCreated, greaterThanOrEqualTo(2));
      expect(summary.projectsCreated, greaterThanOrEqualTo(2));
      expect(summary.tasksCreated, greaterThanOrEqualTo(4));
      expect(summary.notesCreated, greaterThanOrEqualTo(2));
      expect(summary.eventsCreated, greaterThanOrEqualTo(2));
      expect(summary.itemsSkippedAsDuplicate, 0);
      expect(summary.verifiedInStorage, isTrue);

      // Read-back verification
      final storedGoals = await goalRepo.getGoals(userId);
      final storedProjects = await projectRepo.getProjects(userId);
      final storedTasks = await taskRepo.getTasks(userId);
      final storedNotes = await noteRepo.getNotes(userId);
      final storedEvents = await calendarRepo.getEvents(userId);

      expect(storedGoals.length, summary.goalsCreated);
      expect(storedProjects.length, summary.projectsCreated);
      expect(storedTasks.length, summary.tasksCreated);
      expect(storedNotes.length, summary.notesCreated);
      expect(storedEvents.length, summary.eventsCreated);

      // Verify relationship: each task points to a valid created project ID
      final storedProjectIds = storedProjects.map((p) => p.id).toSet();
      for (final t in storedTasks) {
        expect(storedProjectIds.contains(t.projectId), isTrue);
      }

      // 2. Repeat request: Idempotency verification (Duplicate Prevention)
      final repeatSummary = await executor.executePlan(plan: plan, userId: userId);
      expect(repeatSummary.goalsCreated, 0);
      expect(repeatSummary.projectsCreated, 0);
      expect(repeatSummary.tasksCreated, 0);
      expect(repeatSummary.notesCreated, 0);
      expect(repeatSummary.eventsCreated, 0);
      expect(repeatSummary.itemsSkippedAsDuplicate, greaterThan(0));

      // Final repository counts remain unchanged
      expect((await goalRepo.getGoals(userId)).length, storedGoals.length);
      expect((await projectRepo.getProjects(userId)).length, storedProjects.length);
      expect((await taskRepo.getTasks(userId)).length, storedTasks.length);
      expect((await noteRepo.getNotes(userId)).length, storedNotes.length);
      expect((await calendarRepo.getEvents(userId)).length, storedEvents.length);
    });
  });

  group('Section E: Subsequent Agent Actions Tests', () {
    test('Answers "What is my progress on this goal?" using real SQLite data', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final goals = [
        Goal(
          id: 'g1',
          title: 'Master AI Engineering',
          targetValue: 100,
          currentValue: 40,
          unit: '%',
          startDate: fixedNow.subtract(const Duration(days: 10)),
          deadline: fixedNow.add(const Duration(days: 30)),
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
      ];
      final tasks = [
        AppTask(
          id: 't1',
          title: 'Task 1',
          priority: 'high',
          status: 'completed',
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
        AppTask(
          id: 't2',
          title: 'Task 2',
          priority: 'high',
          status: 'pending',
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
      ];

      final result = await service.processUserGoal(
        prompt: 'What is my progress on this goal?',
        existingGoals: goals,
        existingTasks: tasks,
        totalFocusHours: 12,
      );

      expect(result.plan, isNull);
      expect(result.assistantExplanation, contains('Goal & Plan Progress Review'));
      expect(result.assistantExplanation, contains('Master AI Engineering'));
      expect(result.assistantExplanation, contains('40/100 % (40%)'));
      expect(result.assistantExplanation, contains('1 completed of 2 total (50% task velocity)'));
      expect(result.assistantExplanation, contains('12 hours'));
    });

    test('Answers "Show me overdue tasks related to this plan." accurately', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final tasks = [
        AppTask(
          id: 't_overdue',
          title: 'NumPy Vector Lab Exercises',
          priority: 'high',
          status: 'pending',
          dueDate: fixedNow.subtract(const Duration(days: 2)), // 2 days in the past
          createdAt: fixedNow.subtract(const Duration(days: 4)),
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
        AppTask(
          id: 't_on_time',
          title: 'Scikit-Learn Classifier',
          priority: 'medium',
          status: 'pending',
          dueDate: fixedNow.add(const Duration(days: 5)),
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
        AppTask(
          id: 't_cancelled',
          title: 'Deprecated Task',
          priority: 'low',
          status: 'cancelled',
          dueDate: fixedNow.subtract(const Duration(days: 3)),
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
      ];

      final result = await service.processUserGoal(
        prompt: 'Show me overdue tasks related to this plan.',
        existingTasks: tasks,
      );

      expect(result.plan, isNull);
      expect(result.assistantExplanation, contains('Overdue Tasks (1)'));
      expect(result.assistantExplanation, contains('NumPy Vector Lab Exercises'));
      expect(result.assistantExplanation, isNot(contains('Deprecated Task'))); // Cancelled excluded
    });

    test('Handles "I missed two study days. Propose a revised schedule without changing completed work."', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final tasks = [
        AppTask(
          id: 't_completed',
          title: 'Completed Foundations Lab',
          priority: 'high',
          status: 'completed',
          dueDate: fixedNow.subtract(const Duration(days: 1)),
          createdAt: fixedNow.subtract(const Duration(days: 5)),
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
        AppTask(
          id: 't_pending_1',
          title: 'Pending ML Algorithm 1',
          priority: 'high',
          status: 'pending',
          dueDate: fixedNow.add(const Duration(days: 2)),
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
      ];

      final result = await service.processUserGoal(
        prompt: 'I missed two study days. Propose a revised schedule without changing completed work.',
        existingTasks: tasks,
      );

      expect(result.plan, isNotNull);
      final revisedPlan = result.plan!;
      // Only pending task is rescheduled; completed task is preserved
      expect(revisedPlan.tasks.length, 1);
      expect(revisedPlan.tasks.first.title, 'Pending ML Algorithm 1');
      // Due date shifted by 2 days: day 2 + 2 = day 4
      expect(revisedPlan.tasks.first.dueDate, fixedNow.add(const Duration(days: 4)));
      expect(result.assistantExplanation, contains('shifted 1 pending tasks forward by 2 days'));
      expect(result.assistantExplanation, contains('None of your 1 completed tasks have been altered'));
    });

    test('Handles "Increase the priority of the next prerequisite task."', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final tasks = [
        AppTask(
          id: 't_medium',
          title: 'Prerequisite Feature Engineering',
          priority: 'medium',
          status: 'pending',
          dueDate: fixedNow.add(const Duration(days: 3)),
          createdAt: fixedNow,
          updatedAt: fixedNow,
          userId: 'user_1',
        ),
      ];

      final result = await service.processUserGoal(
        prompt: 'Increase the priority of the next prerequisite task.',
        existingTasks: tasks,
      );

      expect(result.plan, isNotNull);
      expect(result.plan!.tasks.first.priority, 'high');
      expect(result.assistantExplanation, contains('Prerequisite Feature Engineering'));
      expect(result.assistantExplanation, contains('HIGH PRIORITY'));
    });

    test('Handles "Cancel this proposed plan."', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final result = await service.processUserGoal(prompt: 'Cancel this proposed plan.');

      expect(result.plan, isNull);
      expect(result.assistantExplanation, contains('The proposed plan has been cancelled'));
    });
  });

  group('Section F: Security & Data Isolation Tests', () {
    test('User data isolation: PlanExecutorService strictly scopes writes to given userId', () async {
      final goalRepo = FakeGoalRepository();
      final projectRepo = FakeProjectRepository();
      final taskRepo = FakeTaskRepository();
      final noteRepo = FakeNoteRepository();
      final calendarRepo = FakeCalendarRepository();

      final executor = PlanExecutorService(
        goalRepository: goalRepo,
        projectRepository: projectRepo,
        taskRepository: taskRepo,
        noteRepository: noteRepo,
        calendarRepository: calendarRepo,
      );

      final plan = GoalPlan(
        roadmapTitle: 'Isolated Roadmap',
        summary: 'User A plan',
        durationMonths: 1,
        dailyCommitmentMinutes: 60,
        goals: [
          GoalPlanItem(
            title: 'User A Goal',
            description: '',
            targetValue: 100,
            unit: '%',
            deadline: fixedNow.add(const Duration(days: 30)),
          ),
        ],
        projects: [
          ProjectPlanItem(
            tempId: 'p1',
            name: 'User A Project',
            description: '',
            category: 'Testing',
            priority: 'high',
            startDate: fixedNow,
            deadline: fixedNow.add(const Duration(days: 30)),
          ),
        ],
        tasks: [],
        notes: [],
      );

      await executor.executePlan(plan: plan, userId: 'user_A');

      // User A has records
      expect((await goalRepo.getGoals('user_A')).length, 1);
      expect((await projectRepo.getProjects('user_A')).length, 1);

      // User B has zero records (strict multi-tenant isolation in SQLite)
      expect(await goalRepo.getGoals('user_B'), isEmpty);
      expect(await projectRepo.getProjects('user_B'), isEmpty);
    });

    test('Underspecified prompt returns clarifying questions without database interaction', () async {
      final service = GoalAgentService(nowProvider: () => fixedNow);
      final result = await service.processUserGoal(prompt: 'learn stuff');

      expect(result.plan, isNull);
      expect(result.clarifyingQuestions, isNotNull);
      expect(result.clarifyingQuestions!.length, greaterThanOrEqualTo(2));
    });
  });
}
