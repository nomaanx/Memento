import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/analytics/domain/services/focus_analytics_service.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/domain/services/daily_planner_engine.dart';
import 'package:memento/features/focus/domain/services/productivity_insights_engine.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Memento Focus Intelligence End-to-End Integration Flow', () {
    late String dbPath;

    setUp(() async {
      dbPath = join(await getDatabasesPath(), 'memento_integration_test.db');
      if (File(dbPath).existsSync()) {
        File(dbPath).deleteSync();
      }
    });

    tearDown(() {
      if (File(dbPath).existsSync()) {
        File(dbPath).deleteSync();
      }
    });

    test('Full lifecycle: project -> task -> focus session -> pause/resume/complete -> stats -> project deletion preservation', () async {
      // 1. Initialize Database at Schema Version 4
      var db = await openDatabase(
        dbPath,
        version: 4,
        onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE projects (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT,
              category TEXT,
              priority TEXT,
              startDate INTEGER,
              deadline INTEGER,
              progress REAL DEFAULT 0.0,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE tasks (
              id TEXT PRIMARY KEY,
              projectId TEXT,
              title TEXT NOT NULL,
              description TEXT,
              priority TEXT,
              status TEXT,
              dueDate INTEGER,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL,
              FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE SET NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE focus_sessions (
              id TEXT PRIMARY KEY,
              userId TEXT NOT NULL,
              taskId TEXT,
              projectId TEXT,
              startTime INTEGER NOT NULL,
              endTime INTEGER,
              plannedDuration INTEGER NOT NULL,
              actualDuration INTEGER NOT NULL,
              status TEXT NOT NULL,
              interruptionCount INTEGER NOT NULL DEFAULT 0,
              createdAt INTEGER NOT NULL,
              completionReason TEXT,
              FOREIGN KEY (taskId) REFERENCES tasks (id) ON DELETE SET NULL,
              FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE SET NULL
            )
          ''');
        },
      );

      final now = DateTime(2026, 10, 19, 10, 0, 0);

      // 2. Create a Project
      final project = Project(
        id: 'proj_e2e_1',
        name: 'Quantum Computing Research',
        description: 'Semester thesis on Qubits',
        createdAt: now,
        updatedAt: now,
        userId: 'student_1',
      );
      await db.insert('projects', {
        'id': project.id,
        'name': project.name,
        'description': project.description,
        'createdAt': project.createdAt.millisecondsSinceEpoch,
        'updatedAt': project.updatedAt.millisecondsSinceEpoch,
        'userId': project.userId,
      });

      // 3. Create a Task inside the Project
      final task = AppTask(
        id: 'task_e2e_1',
        projectId: project.id,
        title: 'Derive Grover Algorithm Complexity',
        status: 'pending',
        priority: 'High',
        dueDate: now.add(const Duration(days: 1)),
        createdAt: now,
        updatedAt: now,
        userId: 'student_1',
      );
      await db.insert('tasks', {
        'id': task.id,
        'projectId': task.projectId,
        'title': task.title,
        'status': task.status,
        'priority': task.priority,
        'dueDate': task.dueDate?.millisecondsSinceEpoch,
        'createdAt': task.createdAt.millisecondsSinceEpoch,
        'updatedAt': task.updatedAt.millisecondsSinceEpoch,
        'userId': task.userId,
      });

      // 4. Start a focus session linked to the task & project
      final session = FocusSession(
        id: 'session_e2e_1',
        userId: 'student_1',
        taskId: task.id,
        projectId: project.id,
        startTime: now,
        plannedDuration: 1500, // 25 min
        actualDuration: 0,
        status: FocusSessionStatus.running,
        interruptionCount: 0,
        createdAt: now,
      );
      await db.insert('focus_sessions', session.toMap());

      // 5. Pause and resume session (tracking interruption & accumulated time)
      final pausedSession = session.copyWith(
        status: FocusSessionStatus.paused,
        actualDuration: 600, // 10 minutes focused before pause
        interruptionCount: 1,
      );
      await db.update('focus_sessions', pausedSession.toMap(), where: 'id = ?', whereArgs: [session.id]);

      // Resume & Complete session
      final completedSession = pausedSession.copyWith(
        status: FocusSessionStatus.completed,
        endTime: now.add(const Duration(minutes: 25)),
        actualDuration: 1500, // 25 minutes total active focus
        completionReason: 'completed',
      );
      await db.update('focus_sessions', completedSession.toMap(), where: 'id = ?', whereArgs: [session.id]);

      // 6. Verify saved session duration
      final sessionsFromDb = await db.query('focus_sessions', where: 'id = ?', whereArgs: [session.id]);
      expect(sessionsFromDb.length, 1);
      final savedSession = FocusSession.fromMap(sessionsFromDb.first);
      expect(savedSession.actualDuration, 1500);
      expect(savedSession.status, FocusSessionStatus.completed);
      expect(savedSession.interruptionCount, 1);
      expect(savedSession.taskId, task.id);
      expect(savedSession.projectId, project.id);

      // 7. Verify Task and Project Focus Statistics
      const analyticsService = FocusAnalyticsService();
      final analytics = analyticsService.calculate(
        sessions: [savedSession],
        projects: [project],
        tasks: [task],
        referenceNow: now,
      );
      expect(analytics.totalFocusSeconds, 1500);
      expect(analytics.todayFocusSeconds, 1500);
      expect(analytics.completedSessionsCount, 1);
      expect(analytics.interruptedSessionsCount, 1);
      expect(analytics.projectBreakdown.length, 1);
      expect(analytics.projectBreakdown.first.projectName, 'Quantum Computing Research');

      // 8. Verify Daily Planner recommendations include the task
      const plannerEngine = DailyPlannerEngine();
      final plan = plannerEngine.generatePlan(
        tasks: [task],
        availableMinutes: 120,
        referenceNow: now,
      );
      expect(plan.recommendedTasks.length, 1);
      expect(plan.recommendedTasks.first.task.id, task.id);
      expect(plan.recommendedTasks.first.score, greaterThan(0));

      // 9. Verify Productivity Insights generation
      const insightsEngine = ProductivityInsightsEngine();
      final insights = insightsEngine.generateInsights(
        sessions: [savedSession],
        projects: [project],
        tasks: [task],
        goals: [],
        analytics: analytics,
        referenceNow: now,
      );
      expect(insights.isNotEmpty, isTrue);

      // 10. Restart / Reopen database layer and verify persistence
      await db.close();
      db = await openDatabase(
        dbPath,
        version: 4,
        onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      );
      final reloadedSessions = await db.query('focus_sessions');
      expect(reloadedSessions.length, 1);
      expect(reloadedSessions.first['id'], session.id);
      expect(reloadedSessions.first['actualDuration'], 1500);

      // 11. Delete the linked project and verify session history survives (ON DELETE SET NULL)
      await db.delete('projects', where: 'id = ?', whereArgs: [project.id]);

      final sessionsAfterProjDelete = await db.query('focus_sessions');
      expect(sessionsAfterProjDelete.length, 1, reason: 'Focus session must survive project deletion');
      expect(sessionsAfterProjDelete.first['projectId'], isNull, reason: 'projectId foreign key should be set to null');
      expect(sessionsAfterProjDelete.first['actualDuration'], 1500, reason: 'Focus history duration is preserved intact');

      // 12. Delete the linked task and verify session history STILL survives
      await db.delete('tasks', where: 'id = ?', whereArgs: [task.id]);

      final sessionsAfterTaskDelete = await db.query('focus_sessions');
      expect(sessionsAfterTaskDelete.length, 1, reason: 'Focus session must survive task deletion');
      expect(sessionsAfterTaskDelete.first['taskId'], isNull, reason: 'taskId foreign key should be set to null');
      expect(sessionsAfterTaskDelete.first['actualDuration'], 1500, reason: 'Total focus metrics survive');

      await db.close();
    });
  });
}
