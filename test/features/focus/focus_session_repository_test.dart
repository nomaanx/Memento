import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('FocusSession SQLite Repository CRUD Tests', () {
    late String dbPath;
    late Database db;

    setUp(() async {
      dbPath = join(await getDatabasesPath(), 'test_focus_repo.db');
      if (File(dbPath).existsSync()) {
        File(dbPath).deleteSync();
      }

      db = await openDatabase(
        dbPath,
        version: 4,
        onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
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
              completionReason TEXT
            )
          ''');
        },
      );
    });

    tearDown(() async {
      await db.close();
      if (File(dbPath).existsSync()) {
        File(dbPath).deleteSync();
      }
    });

    test('Can insert and retrieve a focus session directly in SQLite', () async {
      final now = DateTime(2026, 10, 19, 10, 0, 0);
      final session = FocusSession(
        id: 's_test_1',
        userId: 'user_1',
        taskId: 't_1',
        projectId: 'p_1',
        startTime: now,
        endTime: now.add(const Duration(minutes: 25)),
        plannedDuration: 1500,
        actualDuration: 1500,
        status: FocusSessionStatus.completed,
        interruptionCount: 1,
        createdAt: now,
        completionReason: 'completed',
      );

      await db.insert('focus_sessions', session.toMap());

      final results = await db.query(
        'focus_sessions',
        where: 'userId = ?',
        whereArgs: ['user_1'],
      );

      expect(results.length, 1);
      final retrieved = FocusSession.fromMap(results.first);
      expect(retrieved.id, 's_test_1');
      expect(retrieved.userId, 'user_1');
      expect(retrieved.taskId, 't_1');
      expect(retrieved.projectId, 'p_1');
      expect(retrieved.actualDuration, 1500);
      expect(retrieved.status, FocusSessionStatus.completed);
      expect(retrieved.interruptionCount, 1);
    });

    test('Can query sessions by task and by project', () async {
      final now = DateTime.now();
      await db.insert('focus_sessions', {
        'id': 's1',
        'userId': 'u1',
        'taskId': 'task_a',
        'projectId': 'proj_x',
        'startTime': now.millisecondsSinceEpoch,
        'plannedDuration': 1500,
        'actualDuration': 1500,
        'status': 'completed',
        'interruptionCount': 0,
        'createdAt': now.millisecondsSinceEpoch,
      });

      await db.insert('focus_sessions', {
        'id': 's2',
        'userId': 'u1',
        'taskId': 'task_b',
        'projectId': 'proj_x',
        'startTime': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
        'plannedDuration': 1500,
        'actualDuration': 1500,
        'status': 'completed',
        'interruptionCount': 0,
        'createdAt': now.millisecondsSinceEpoch,
      });

      final forTaskA = await db.query('focus_sessions', where: 'taskId = ?', whereArgs: ['task_a']);
      expect(forTaskA.length, 1);
      expect(forTaskA.first['id'], 's1');

      final forProjX = await db.query('focus_sessions', where: 'projectId = ?', whereArgs: ['proj_x']);
      expect(forProjX.length, 2);
    });
  });
}
