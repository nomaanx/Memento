import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:io';
import 'package:path/path.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('Database migration from v1 to v2 works and uses ON DELETE SET NULL', () async {
    final dbPath = join(await getDatabasesPath(), 'test_migration.db');
    if (File(dbPath).existsSync()) {
      File(dbPath).deleteSync();
    }

    // Step 1: Create v1 database
    var db = await openDatabase(
      dbPath,
      version: 1,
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
            FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE CASCADE
          )
        ''');
      },
    );

    // Insert dummy data
    await db.insert('projects', {
      'id': 'p1',
      'name': 'Project 1',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });
    
    await db.insert('tasks', {
      'id': 't1',
      'projectId': 'p1',
      'title': 'Task 1',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });

    await db.close();

    // Step 2: Open with v2 to trigger migration
    db = await openDatabase(
      dbPath,
      version: 2,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Migrate tasks table from ON DELETE CASCADE to ON DELETE SET NULL
          await db.execute('''
            CREATE TABLE tasks_new (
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
          await db.execute('INSERT INTO tasks_new SELECT * FROM tasks');
          await db.execute('DROP TABLE tasks');
          await db.execute('ALTER TABLE tasks_new RENAME TO tasks');
        }
      }
    );

    // Verify data survived
    final tasks = await db.query('tasks');
    expect(tasks.length, 1);
    expect(tasks.first['id'], 't1');
    expect(tasks.first['projectId'], 'p1');

    // Step 3: Test ON DELETE SET NULL behavior
    await db.delete('projects', where: 'id = ?', whereArgs: ['p1']);

    final tasksAfterDelete = await db.query('tasks');
    expect(tasksAfterDelete.length, 1, reason: 'Task should survive project deletion');
    expect(tasksAfterDelete.first['projectId'], isNull, reason: 'projectId should be set to null');

    await db.close();
  });

  test('Database migration from v2 to v3 creates new module tables and preserves data', () async {
    final dbPath = join(await getDatabasesPath(), 'test_migration_v3.db');
    if (File(dbPath).existsSync()) {
      File(dbPath).deleteSync();
    }

    // Step 1: Create v2 database
    var db = await openDatabase(
      dbPath,
      version: 2,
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
          CREATE TABLE notes (
            id TEXT PRIMARY KEY,
            projectId TEXT,
            title TEXT NOT NULL,
            content TEXT NOT NULL,
            category TEXT,
            tags TEXT,
            pinned INTEGER DEFAULT 0,
            createdAt INTEGER NOT NULL,
            updatedAt INTEGER NOT NULL,
            userId TEXT NOT NULL
          )
        ''');
      },
    );

    // Insert dummy data in v2
    await db.insert('projects', {
      'id': 'p1',
      'name': 'Semester Project',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });
    await db.insert('tasks', {
      'id': 't1',
      'projectId': 'p1',
      'title': 'Write Documentation',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });
    await db.insert('notes', {
      'id': 'n1',
      'title': 'Project Ideas',
      'content': 'Ideas list',
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });

    await db.close();

    // Step 2: Open with v3 to trigger migration
    db = await openDatabase(
      dbPath,
      version: 3,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS goals (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              targetValue REAL,
              currentValue REAL,
              unit TEXT,
              startDate INTEGER,
              deadline INTEGER,
              status TEXT,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS events (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              startTime INTEGER NOT NULL,
              endTime INTEGER,
              isAllDay INTEGER DEFAULT 0,
              location TEXT,
              taskId TEXT,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS documents (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              path TEXT NOT NULL,
              fileType TEXT,
              fileSize INTEGER,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS journal_entries (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              content TEXT NOT NULL,
              date INTEGER NOT NULL,
              mood TEXT,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL,
              userId TEXT NOT NULL
            )
          ''');
        }
      },
    );

    // Verify existing data preserved
    final projects = await db.query('projects');
    expect(projects.length, 1);
    expect(projects.first['name'], 'Semester Project');

    final tasks = await db.query('tasks');
    expect(tasks.length, 1);
    expect(tasks.first['title'], 'Write Documentation');

    final notes = await db.query('notes');
    expect(notes.length, 1);
    expect(notes.first['title'], 'Project Ideas');

    // Verify new tables exist and can accept records
    await db.insert('goals', {
      'id': 'g1',
      'title': 'Ace Viva',
      'targetValue': 100.0,
      'currentValue': 80.0,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'userId': 'user1'
    });
    final goals = await db.query('goals');
    expect(goals.length, 1);
    expect(goals.first['title'], 'Ace Viva');

    await db.close();
  });

  test('Database migration from v3 to v4 creates focus_sessions table and preserves all existing data and handles ON DELETE SET NULL', () async {
    final dbPath = join(await getDatabasesPath(), 'test_migration_v4.db');
    if (File(dbPath).existsSync()) {
      File(dbPath).deleteSync();
    }

    // Step 1: Create v3 database
    var db = await openDatabase(
      dbPath,
      version: 3,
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
          CREATE TABLE goals (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            targetValue REAL,
            currentValue REAL,
            unit TEXT,
            startDate INTEGER,
            deadline INTEGER,
            status TEXT,
            createdAt INTEGER NOT NULL,
            updatedAt INTEGER NOT NULL,
            userId TEXT NOT NULL
          )
        ''');
      },
    );

    // Insert dummy records in v3
    await db.insert('projects', {
      'id': 'p10',
      'name': 'AI Dissertation',
      'createdAt': 1000,
      'updatedAt': 1000,
      'userId': 'user1',
    });
    await db.insert('tasks', {
      'id': 't10',
      'projectId': 'p10',
      'title': 'Train Model',
      'createdAt': 1000,
      'updatedAt': 1000,
      'userId': 'user1',
    });
    await db.insert('goals', {
      'id': 'g10',
      'title': 'Publish Paper',
      'targetValue': 1.0,
      'currentValue': 0.5,
      'createdAt': 1000,
      'updatedAt': 1000,
      'userId': 'user1',
    });

    await db.close();

    // Step 2: Open with v4 to trigger migration
    db = await openDatabase(
      dbPath,
      version: 4,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS focus_sessions (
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
          await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_userId ON focus_sessions (userId)');
          await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_startTime ON focus_sessions (startTime)');
          await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_taskId ON focus_sessions (taskId)');
          await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_projectId ON focus_sessions (projectId)');
        }
      },
    );

    // Verify existing data preserved
    final projects = await db.query('projects');
    expect(projects.length, 1);
    expect(projects.first['name'], 'AI Dissertation');

    final tasks = await db.query('tasks');
    expect(tasks.length, 1);
    expect(tasks.first['title'], 'Train Model');

    final goals = await db.query('goals');
    expect(goals.length, 1);
    expect(goals.first['title'], 'Publish Paper');

    // Insert a focus session linked to task and project
    await db.insert('focus_sessions', {
      'id': 's1',
      'userId': 'user1',
      'taskId': 't10',
      'projectId': 'p10',
      'startTime': 2000,
      'endTime': 3500,
      'plannedDuration': 1500,
      'actualDuration': 1500,
      'status': 'completed',
      'interruptionCount': 0,
      'createdAt': 2000,
      'completionReason': 'completed',
    });

    final sessions = await db.query('focus_sessions');
    expect(sessions.length, 1);
    expect(sessions.first['taskId'], 't10');
    expect(sessions.first['projectId'], 'p10');
    expect(sessions.first['actualDuration'], 1500);

    // Delete task and verify session is preserved with taskId = null
    await db.delete('tasks', where: 'id = ?', whereArgs: ['t10']);
    final sessionsAfterTaskDel = await db.query('focus_sessions');
    expect(sessionsAfterTaskDel.length, 1, reason: 'Session must survive task deletion');
    expect(sessionsAfterTaskDel.first['taskId'], isNull, reason: 'taskId must be set to null');
    expect(sessionsAfterTaskDel.first['projectId'], 'p10', reason: 'projectId must still be intact');

    // Delete project and verify session is preserved with projectId = null
    await db.delete('projects', where: 'id = ?', whereArgs: ['p10']);
    final sessionsAfterProjectDel = await db.query('focus_sessions');
    expect(sessionsAfterProjectDel.length, 1, reason: 'Session must survive project deletion');
    expect(sessionsAfterProjectDel.first['projectId'], isNull, reason: 'projectId must be set to null');
    expect(sessionsAfterProjectDel.first['actualDuration'], 1500, reason: 'Focus history metrics must not be lost');

    await db.close();
  });
}
