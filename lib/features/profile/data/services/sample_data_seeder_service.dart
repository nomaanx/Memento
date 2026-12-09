import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import 'package:memento/features/goals/domain/repositories/goal_repository.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/projects/domain/repositories/project_repository.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/repositories/task_repository.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/notes/data/repositories/note_repository.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';
import 'package:memento/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:memento/features/calendar/presentation/providers/calendar_provider.dart';

final sampleDataSeederServiceProvider = Provider<SampleDataSeederService>((ref) {
  return SampleDataSeederService(
    auth: FirebaseAuth.instance,
    goalRepo: ref.watch(goalRepositoryProvider),
    projectRepo: ref.watch(projectRepositoryProvider),
    taskRepo: ref.watch(taskRepositoryProvider),
    noteRepo: ref.watch(noteRepositoryProvider),
    calendarRepo: ref.watch(calendarRepositoryProvider),
  );
});

class SampleDataSeederResult {
  final bool success;
  final String message;
  final int goalsCreated;
  final int projectsCreated;
  final int tasksCreated;
  final int eventsCreated;
  final int notesCreated;
  final int skippedDuplicates;

  const SampleDataSeederResult({
    required this.success,
    required this.message,
    this.goalsCreated = 0,
    this.projectsCreated = 0,
    this.tasksCreated = 0,
    this.eventsCreated = 0,
    this.notesCreated = 0,
    this.skippedDuplicates = 0,
  });

  int get totalRecordsCreated =>
      goalsCreated + projectsCreated + tasksCreated + eventsCreated + notesCreated;
}

class SampleDataSeederService {
  static const String targetEmail = 'nomanshaikh9487@gmail.com';

  final FirebaseAuth _auth;
  final GoalRepository goalRepo;
  final ProjectRepository projectRepo;
  final TaskRepository taskRepo;
  final NoteRepository noteRepo;
  final CalendarRepository calendarRepo;
  final Uuid _uuid;

  SampleDataSeederService({
    FirebaseAuth? auth,
    required this.goalRepo,
    required this.projectRepo,
    required this.taskRepo,
    required this.noteRepo,
    required this.calendarRepo,
    Uuid? uuid,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _uuid = uuid ?? const Uuid();

  /// Idempotently populates sample dataset exclusively for the verified target account.
  Future<SampleDataSeederResult> seedSampleData() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const SampleDataSeederResult(
        success: false,
        message: 'No authenticated user session found. Please sign in as $targetEmail first.',
      );
    }

    final email = (user.email ?? '').trim().toLowerCase();
    if (email != targetEmail) {
      return SampleDataSeederResult(
        success: false,
        message: 'Current account ($email) does not match target account $targetEmail. Seeding was safely aborted to protect existing data.',
      );
    }

    final userId = user.uid;
    debugPrint('[SAMPLE_DATA_SEEDER] Target account verified (UID: $userId, Email: $email). Executing idempotent seed...');

    int goalsCreated = 0;
    int projectsCreated = 0;
    int tasksCreated = 0;
    int eventsCreated = 0;
    int notesCreated = 0;
    int skippedDuplicates = 0;

    final now = DateTime.now();

    // 1. Fetch existing user records for idempotent deduplication
    final existingGoals = await goalRepo.getGoals(userId);
    final existingProjects = await projectRepo.getProjects(userId);
    final existingTasks = await taskRepo.getTasks(userId);
    final existingNotes = await noteRepo.getNotes(userId);
    final existingEvents = await calendarRepo.getEvents(userId);

    final existingGoalTitles = {for (final g in existingGoals) g.title.toLowerCase().trim()};
    final existingProjectMap = {for (final p in existingProjects) p.name.toLowerCase().trim(): p.id};
    final existingTaskKeys = {
      for (final t in existingTasks)
        '${t.title.toLowerCase().trim()}_${t.projectId ?? 'none'}'
    };
    final existingNoteTitles = {for (final n in existingNotes) n.title.toLowerCase().trim()};
    final existingEventTitles = {for (final e in existingEvents) e.title.toLowerCase().trim()};

    // 2. Seed Goals
    final sampleGoals = [
      Goal(
        id: _uuid.v4(),
        title: 'Develop practical AI engineering skills',
        description: 'Master core machine learning, transformer models, prompt engineering, and RAG pipelines.',
        targetValue: 100,
        currentValue: 35,
        unit: '%',
        startDate: now.subtract(const Duration(days: 30)),
        deadline: now.add(const Duration(days: 335)),
        status: 'in_progress',
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
        userId: userId,
      ),
      Goal(
        id: _uuid.v4(),
        title: 'Complete an end-to-end AI application',
        description: 'Design, evaluate, containerize, and deploy a full-stack Gemini assistant with SQLite persistence.',
        targetValue: 100,
        currentValue: 20,
        unit: '%',
        startDate: now.subtract(const Duration(days: 15)),
        deadline: now.add(const Duration(days: 165)),
        status: 'in_progress',
        createdAt: now.subtract(const Duration(days: 15)),
        updatedAt: now,
        userId: userId,
      ),
      Goal(
        id: _uuid.v4(),
        title: 'Establish a consistent weekly focus routine',
        description: 'Complete at least 10 hours of focused deep-work blocks each week.',
        targetValue: 10,
        currentValue: 6,
        unit: 'hours/week',
        startDate: now.subtract(const Duration(days: 7)),
        deadline: now.add(const Duration(days: 90)),
        status: 'in_progress',
        createdAt: now.subtract(const Duration(days: 7)),
        updatedAt: now,
        userId: userId,
      ),
    ];

    for (final g in sampleGoals) {
      if (existingGoalTitles.contains(g.title.toLowerCase().trim())) {
        skippedDuplicates++;
      } else {
        await goalRepo.createGoal(g);
        existingGoalTitles.add(g.title.toLowerCase().trim());
        goalsCreated++;
      }
    }

    // 3. Seed Projects
    final sampleProjects = [
      Project(
        id: _uuid.v4(),
        name: 'Python and machine-learning foundations',
        description: 'NumPy matrix manipulation, vector calculus, linear regression, and scikit-learn classifiers.',
        category: 'Foundations',
        priority: 'high',
        startDate: now.subtract(const Duration(days: 20)),
        deadline: now.add(const Duration(days: 40)),
        progress: 0.6,
        createdAt: now.subtract(const Duration(days: 20)),
        updatedAt: now,
        userId: userId,
      ),
      Project(
        id: _uuid.v4(),
        name: 'Practical machine-learning portfolio',
        description: 'End-to-end tabular and computer vision projects with cross-validation and hyperparameter tuning.',
        category: 'Portfolio',
        priority: 'high',
        startDate: now,
        deadline: now.add(const Duration(days: 75)),
        progress: 0.2,
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      Project(
        id: _uuid.v4(),
        name: 'Gemini-powered AI assistant project',
        description: 'Goal-to-Execution agent orchestrator with structured JSON schema and tool execution.',
        category: 'Engineering',
        priority: 'high',
        startDate: now,
        deadline: now.add(const Duration(days: 90)),
        progress: 0.35,
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      Project(
        id: _uuid.v4(),
        name: 'Memento productivity improvement and review',
        description: 'Analytics hardening, notification scheduling, and productivity metrics refinement.',
        category: 'Productivity',
        priority: 'medium',
        startDate: now.subtract(const Duration(days: 10)),
        deadline: now.add(const Duration(days: 30)),
        progress: 0.8,
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now,
        userId: userId,
      ),
    ];

    final projectMap = <String, String>{};
    for (final p in sampleProjects) {
      final key = p.name.toLowerCase().trim();
      if (existingProjectMap.containsKey(key)) {
        projectMap[key] = existingProjectMap[key]!;
        skippedDuplicates++;
      } else {
        await projectRepo.createProject(p);
        projectMap[key] = p.id;
        existingProjectMap[key] = p.id;
        projectsCreated++;
      }
    }

    // 4. Seed Tasks linked to Projects
    final p1Id = projectMap['python and machine-learning foundations'];
    final p2Id = projectMap['practical machine-learning portfolio'];
    final p3Id = projectMap['gemini-powered ai assistant project'];
    final p4Id = projectMap['memento productivity improvement and review'];

    final sampleTasks = [
      AppTask(
        id: _uuid.v4(),
        projectId: p1Id,
        title: 'Review linear algebra & matrix dot products in NumPy',
        description: 'Implement vector projection and determinant calculations.',
        priority: 'high',
        status: 'completed',
        dueDate: now.subtract(const Duration(days: 5)),
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now.subtract(const Duration(days: 5)),
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p1Id,
        title: 'Implement gradient descent optimization for linear regression',
        description: 'Derive cost function gradient and implement learning rate scheduler.',
        priority: 'high',
        status: 'completed',
        dueDate: now.subtract(const Duration(days: 2)),
        createdAt: now.subtract(const Duration(days: 7)),
        updatedAt: now.subtract(const Duration(days: 2)),
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p1Id,
        title: 'Study decision trees and random forests ensemble methods',
        description: 'Explore information gain, Gini impurity, and feature importance.',
        priority: 'medium',
        status: 'pending',
        dueDate: now.add(const Duration(days: 3)),
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p2Id,
        title: 'Select classification dataset and perform EDA',
        description: 'Analyze distribution, missing values, and correlation matrix.',
        priority: 'high',
        status: 'pending',
        dueDate: now.add(const Duration(days: 5)),
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p2Id,
        title: 'Train baseline LightGBM model and log cross-validation metrics',
        description: 'Compute 5-fold F1-score and confusion matrix.',
        priority: 'medium',
        status: 'pending',
        dueDate: now.add(const Duration(days: 12)),
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p3Id,
        title: 'Design GoalPlan JSON schema and schema validator',
        description: 'Support milestones, project dependencies, and weekly tasks.',
        priority: 'high',
        status: 'completed',
        dueDate: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p3Id,
        title: 'Integrate Gemini Developer API with structured tool executor',
        description: 'Ensure bounded loop, timeout handling, and repository writes.',
        priority: 'high',
        status: 'in_progress',
        dueDate: now.add(const Duration(days: 4)),
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      AppTask(
        id: _uuid.v4(),
        projectId: p4Id,
        title: 'Audit SQLite focus analytics queries and date boundaries',
        description: 'Verify streak calculation and completed session aggregation.',
        priority: 'high',
        status: 'completed',
        dueDate: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 1)),
        userId: userId,
      ),
    ];

    for (final t in sampleTasks) {
      final key = '${t.title.toLowerCase().trim()}_${t.projectId ?? 'none'}';
      if (existingTaskKeys.contains(key)) {
        skippedDuplicates++;
      } else {
        await taskRepo.createTask(t);
        existingTaskKeys.add(key);
        tasksCreated++;
      }
    }

    // 5. Seed Calendar Events
    final sampleEvents = [
      CalendarEvent(
        id: _uuid.v4(),
        title: 'Deep Work: Machine Learning Study Block',
        description: 'Dedicated 2-hour session focusing on gradient descent & backprop.',
        startTime: now.add(const Duration(days: 1, hours: 2)),
        endTime: now.add(const Duration(days: 1, hours: 4)),
        isAllDay: false,
        location: 'Study Desk',
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
      CalendarEvent(
        id: _uuid.v4(),
        title: 'Weekly AI Project Architecture Review',
        description: 'Evaluate weekly task velocity, milestone adherence, and replan backlog.',
        startTime: now.add(const Duration(days: 3, hours: 5)),
        endTime: now.add(const Duration(days: 3, hours: 6)),
        isAllDay: false,
        location: 'Virtual',
        createdAt: now,
        updatedAt: now,
        userId: userId,
      ),
    ];

    for (final e in sampleEvents) {
      final key = e.title.toLowerCase().trim();
      if (existingEventTitles.contains(key)) {
        skippedDuplicates++;
      } else {
        await calendarRepo.createEvent(e);
        existingEventTitles.add(key);
        eventsCreated++;
      }
    }

    // 6. Seed Knowledge Notes
    final sampleNotes = [
      Note(
        id: _uuid.v4(),
        projectId: p1Id,
        title: 'Python & NumPy Vectorization Guide',
        content: '''
### NumPy Vectorization Best Practices
- Avoid Python `for` loops over multi-dimensional arrays.
- Use broadcasting: `(M, 1) + (1, N) -> (M, N)` for pairwise computations.
- Prefer `np.einsum` or `np.dot` for clean tensor contractions.
- Verify array contiguous layout using `arr.flags['C_CONTIGUOUS']`.
''',
        category: 'Study Notes',
        tags: 'python, numpy, vectorization, performance',
        pinned: true,
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now,
        userId: userId,
      ),
      Note(
        id: _uuid.v4(),
        projectId: p1Id,
        title: 'Supervised Learning Loss Functions Cheatsheet',
        content: '''
### Loss Function Selection Guide
- **Regression:**
  - MSE: `1/n sum (y - y_hat)^2` (sensitive to outliers)
  - MAE: `1/n sum |y - y_hat|` (robust to outliers)
  - Huber Loss: smooth combination of MSE near 0 and MAE far from 0.
- **Classification:**
  - Binary Cross-Entropy: `- [y log p + (1-y) log (1-p)]`
  - Categorical Cross-Entropy: `- sum y_c log p_c`
''',
        category: 'Study Notes',
        tags: 'machine-learning, loss-functions, math',
        pinned: true,
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now,
        userId: userId,
      ),
      Note(
        id: _uuid.v4(),
        projectId: p3Id,
        title: 'RAG Pipeline & Context Retrieval Principles',
        content: '''
### Retrieval-Augmented Generation Architecture
1. **Document Chunking:** Fixed-size with semantic paragraph boundaries.
2. **Dense Embeddings:** Map questions and text passages into shared vector space.
3. **Hybrid Search:** Combine BM25 keyword matching with dense cosine similarity.
4. **Prompt Delimiters:** Use unambiguous markdown markers for injected context.
''',
        category: 'Architecture',
        tags: 'ai, rag, gemini, system-design',
        pinned: true,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
        userId: userId,
      ),
    ];

    for (final n in sampleNotes) {
      final key = n.title.toLowerCase().trim();
      if (existingNoteTitles.contains(key)) {
        skippedDuplicates++;
      } else {
        await noteRepo.createNote(n);
        existingNoteTitles.add(key);
        notesCreated++;
      }
    }

    final summary = SampleDataSeederResult(
      success: true,
      message: 'Successfully seeded verified sample dataset for $targetEmail.',
      goalsCreated: goalsCreated,
      projectsCreated: projectsCreated,
      tasksCreated: tasksCreated,
      eventsCreated: eventsCreated,
      notesCreated: notesCreated,
      skippedDuplicates: skippedDuplicates,
    );

    debugPrint('[SAMPLE_DATA_SEEDER] Seeding summary: ${summary.totalRecordsCreated} created, $skippedDuplicates skipped.');
    return summary;
  }
}
