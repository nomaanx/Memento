import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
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

class PlanExecutionSummary {
  final int goalsCreated;
  final int projectsCreated;
  final int tasksCreated;
  final int notesCreated;
  final int eventsCreated;
  final int itemsSkippedAsDuplicate;
  final List<String> createdProjectIds;
  final bool verifiedInStorage;

  const PlanExecutionSummary({
    required this.goalsCreated,
    required this.projectsCreated,
    required this.tasksCreated,
    required this.notesCreated,
    this.eventsCreated = 0,
    required this.itemsSkippedAsDuplicate,
    required this.createdProjectIds,
    required this.verifiedInStorage,
  });

  int get totalRecordsCreated =>
      goalsCreated + projectsCreated + tasksCreated + notesCreated + eventsCreated;
}

class PlanExecutorService {
  final GoalRepository goalRepository;
  final ProjectRepository projectRepository;
  final TaskRepository taskRepository;
  final NoteRepository noteRepository;
  final CalendarRepository? calendarRepository;
  final Uuid _uuid;

  PlanExecutorService({
    required this.goalRepository,
    required this.projectRepository,
    required this.taskRepository,
    required this.noteRepository,
    this.calendarRepository,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  /// Executes approved plan against SQLite repositories with duplicate detection and read-back verification.
  Future<PlanExecutionSummary> executePlan({
    required GoalPlan plan,
    required String userId,
    void Function(String stepMessage, double progressFraction)? onProgress,
  }) async {
    int goalsCreated = 0;
    int projectsCreated = 0;
    int tasksCreated = 0;
    int notesCreated = 0;
    int eventsCreated = 0;
    int itemsSkipped = 0;
    final createdProjectIds = <String>[];

    final now = DateTime.now();

    // 1. Fetch existing records for duplicate prevention
    onProgress?.call('Auditing existing records...', 0.05);
    final existingGoals = await goalRepository.getGoals(userId);
    final existingProjects = await projectRepository.getProjects(userId);
    final existingTasks = await taskRepository.getTasks(userId);
    final existingNotes = await noteRepository.getNotes(userId);
    final existingEvents = calendarRepository != null ? await calendarRepository!.getEvents(userId) : <CalendarEvent>[];

    final existingGoalTitles = {for (final g in existingGoals) g.title.toLowerCase().trim()};
    final existingProjectMap = {for (final p in existingProjects) p.name.toLowerCase().trim(): p.id};
    final existingTaskKeys = {
      for (final t in existingTasks)
        '${t.title.toLowerCase().trim()}_${t.projectId ?? 'none'}'
    };
    final existingNoteTitles = {for (final n in existingNotes) n.title.toLowerCase().trim()};
    final existingEventKeys = {
      for (final e in existingEvents)
        '${e.title.toLowerCase().trim()}_${e.startTime.millisecondsSinceEpoch}'
    };

    // 2. Create Goals
    final totalSteps = plan.goals.length +
        plan.projects.length +
        plan.tasks.length +
        plan.notes.length +
        plan.events.length;
    int completedStep = 0;

    for (final g in plan.goals) {
      final cleanTitle = g.title.trim();
      if (existingGoalTitles.contains(cleanTitle.toLowerCase())) {
        itemsSkipped++;
        debugPrint('[PLAN_EXECUTOR] Skipping duplicate goal: "$cleanTitle"');
      } else {
        final goalId = _uuid.v4();
        final newGoal = Goal(
          id: goalId,
          title: cleanTitle,
          description: g.description,
          targetValue: g.targetValue,
          currentValue: 0.0,
          unit: g.unit,
          startDate: now,
          deadline: g.deadline,
          status: 'in_progress',
          createdAt: now,
          updatedAt: now,
          userId: userId,
        );
        await goalRepository.createGoal(newGoal);
        existingGoalTitles.add(cleanTitle.toLowerCase());
        goalsCreated++;
      }
      completedStep++;
      onProgress?.call('Created goal: $cleanTitle', completedStep / (totalSteps == 0 ? 1 : totalSteps));
    }

    // 3. Create Projects and build tempId -> real UUID mapping
    final projectTempIdToRealId = <String, String>{};

    for (final p in plan.projects) {
      final cleanName = p.name.trim();
      final lowerName = cleanName.toLowerCase();

      String realProjectId;
      if (existingProjectMap.containsKey(lowerName)) {
        realProjectId = existingProjectMap[lowerName]!;
        itemsSkipped++;
        debugPrint('[PLAN_EXECUTOR] Reusing existing project: "$cleanName" (id=$realProjectId)');
      } else {
        realProjectId = _uuid.v4();
        final newProject = Project(
          id: realProjectId,
          name: cleanName,
          description: p.description,
          category: p.category,
          priority: p.priority,
          startDate: p.startDate,
          deadline: p.deadline,
          progress: 0.0,
          createdAt: now,
          updatedAt: now,
          userId: userId,
        );
        await projectRepository.createProject(newProject);
        existingProjectMap[lowerName] = realProjectId;
        projectsCreated++;
      }

      projectTempIdToRealId[p.tempId] = realProjectId;
      createdProjectIds.add(realProjectId);

      completedStep++;
      onProgress?.call('Configured project: $cleanName', completedStep / (totalSteps == 0 ? 1 : totalSteps));
    }

    // 4. Create Tasks
    final taskTempIdToRealId = <String, String>{};
    int taskIdx = 1;

    for (final t in plan.tasks) {
      final cleanTitle = t.title.trim();
      final targetProjectId = projectTempIdToRealId[t.projectTempId];
      final taskKey = '${cleanTitle.toLowerCase()}_${targetProjectId ?? 'none'}';
      final taskTempId = 'task_$taskIdx';

      String realTaskId;
      if (existingTaskKeys.contains(taskKey)) {
        itemsSkipped++;
        debugPrint('[PLAN_EXECUTOR] Skipping duplicate task: "$cleanTitle"');
        final existing = existingTasks.firstWhere((x) =>
            x.title.toLowerCase().trim() == cleanTitle.toLowerCase() &&
            (x.projectId ?? 'none') == (targetProjectId ?? 'none'));
        realTaskId = existing.id;
      } else {
        realTaskId = _uuid.v4();
        final newTask = AppTask(
          id: realTaskId,
          projectId: targetProjectId,
          title: cleanTitle,
          description: t.description,
          priority: t.priority,
          status: 'pending',
          dueDate: t.dueDate,
          createdAt: now,
          updatedAt: now,
          userId: userId,
        );
        await taskRepository.createTask(newTask);
        existingTaskKeys.add(taskKey);
        tasksCreated++;
      }
      taskTempIdToRealId[taskTempId] = realTaskId;
      taskIdx++;

      completedStep++;
      onProgress?.call('Created task: $cleanTitle', completedStep / (totalSteps == 0 ? 1 : totalSteps));
    }

    // 5. Create Notes
    for (final n in plan.notes) {
      final cleanTitle = n.title.trim();
      if (existingNoteTitles.contains(cleanTitle.toLowerCase())) {
        itemsSkipped++;
        debugPrint('[PLAN_EXECUTOR] Skipping duplicate note: "$cleanTitle"');
      } else {
        final noteId = _uuid.v4();
        final newNote = Note(
          id: noteId,
          title: cleanTitle,
          content: n.content,
          category: n.category,
          tags: n.tags,
          pinned: true,
          createdAt: now,
          updatedAt: now,
          userId: userId,
        );
        await noteRepository.createNote(newNote);
        existingNoteTitles.add(cleanTitle.toLowerCase());
        notesCreated++;
      }
      completedStep++;
      onProgress?.call('Created note: $cleanTitle', completedStep / (totalSteps == 0 ? 1 : totalSteps));
    }

    // 6. Create Calendar Events
    if (calendarRepository != null) {
      for (final e in plan.events) {
        final cleanTitle = e.title.trim();
        final eventKey = '${cleanTitle.toLowerCase()}_${e.startTime.millisecondsSinceEpoch}';

        if (existingEventKeys.contains(eventKey)) {
          itemsSkipped++;
          debugPrint('[PLAN_EXECUTOR] Skipping duplicate event: "$cleanTitle"');
        } else {
          final eventId = _uuid.v4();
          final linkedTaskId = e.taskTempId != null ? taskTempIdToRealId[e.taskTempId] : null;
          final newEvent = CalendarEvent(
            id: eventId,
            title: cleanTitle,
            description: e.description,
            startTime: e.startTime,
            endTime: e.endTime,
            isAllDay: false,
            location: e.location,
            taskId: linkedTaskId,
            createdAt: now,
            updatedAt: now,
            userId: userId,
          );
          await calendarRepository!.createEvent(newEvent);
          existingEventKeys.add(eventKey);
          eventsCreated++;
        }
        completedStep++;
        onProgress?.call('Scheduled study event: $cleanTitle', completedStep / (totalSteps == 0 ? 1 : totalSteps));
      }
    }

    // 7. Read-back storage verification
    onProgress?.call('Verifying database persistence...', 0.98);
    final verifyProjects = await projectRepository.getProjects(userId);
    final verified = verifyProjects.any((p) => createdProjectIds.contains(p.id)) ||
        (projectsCreated == 0 && itemsSkipped > 0);

    onProgress?.call('Plan execution complete!', 1.0);

    return PlanExecutionSummary(
      goalsCreated: goalsCreated,
      projectsCreated: projectsCreated,
      tasksCreated: tasksCreated,
      notesCreated: notesCreated,
      eventsCreated: eventsCreated,
      itemsSkippedAsDuplicate: itemsSkipped,
      createdProjectIds: createdProjectIds,
      verifiedInStorage: verified,
    );
  }
}
