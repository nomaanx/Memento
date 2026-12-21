import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:memento/core/database/database_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('purgeTo2027GoalsOnly keeps 2027 goals and isolates other users', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE projects (id TEXT PRIMARY KEY, name TEXT NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
        await db.execute('CREATE TABLE tasks (id TEXT PRIMARY KEY, title TEXT NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
        await db.execute('CREATE TABLE notes (id TEXT PRIMARY KEY, title TEXT NOT NULL, content TEXT NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
        await db.execute('CREATE TABLE journal_entries (id TEXT PRIMARY KEY, title TEXT NOT NULL, content TEXT NOT NULL, date INTEGER NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
        await db.execute('CREATE TABLE calendar_events (id TEXT PRIMARY KEY, title TEXT NOT NULL, startTime INTEGER NOT NULL, endTime INTEGER NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
        await db.execute('CREATE TABLE focus_sessions (id TEXT PRIMARY KEY, userId TEXT NOT NULL, startTime INTEGER NOT NULL, plannedDuration INTEGER NOT NULL, actualDuration INTEGER NOT NULL, status TEXT NOT NULL, createdAt INTEGER NOT NULL)');
        await db.execute('CREATE TABLE goals (id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT, deadline INTEGER, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
      },
    );

    const u1 = 'user_1';
    const u2 = 'other_user_id';
    final now = DateTime(2026, 12, 21).millisecondsSinceEpoch;
    final d2027 = DateTime(2027, 6, 30).millisecondsSinceEpoch;
    final d2026 = DateTime(2026, 12, 31).millisecondsSinceEpoch;

    // Seed user_1 data
    await db.insert('projects', {'id': 'p1', 'name': 'Old Proj', 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('tasks', {'id': 't1', 'title': 'Old Task', 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('notes', {'id': 'n1', 'title': 'Old Note', 'content': 'c', 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('journal_entries', {'id': 'j1', 'title': 'J', 'content': 'c', 'date': now, 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('calendar_events', {'id': 'e1', 'title': 'E', 'startTime': now, 'endTime': now, 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('focus_sessions', {'id': 'f1', 'userId': u1, 'startTime': now, 'plannedDuration': 1500, 'actualDuration': 1500, 'status': 'completed', 'createdAt': now});
    await db.insert('goals', {'id': 'g_2026', 'title': '2026 Goal', 'description': 'Old', 'deadline': d2026, 'createdAt': now, 'updatedAt': now, 'userId': u1});
    await db.insert('goals', {'id': 'g_2027', 'title': 'SignalFoundry 2027', 'description': 'Keep', 'deadline': d2027, 'createdAt': now, 'updatedAt': now, 'userId': u1});

    // Seed other_user_id data
    await db.insert('tasks', {'id': 't_other', 'title': 'Other Task', 'createdAt': now, 'updatedAt': now, 'userId': u2});
    await db.insert('goals', {'id': 'g_other', 'title': 'Other 2026 Goal', 'description': 'Keep', 'deadline': d2026, 'createdAt': now, 'updatedAt': now, 'userId': u2});

    final summary = await DatabaseHelper.purgeTo2027GoalsOnly(
      u1,
      rawDatabaseOverride: db,
    );

    expect(summary['deletedProjects'], 1);
    expect(summary['deletedTasks'], 1);
    expect(summary['deletedNotes'], 1);
    expect(summary['deletedJournal'], 1);
    expect(summary['deletedEvents'], 1);
    expect(summary['deletedFocus'], 1);
    expect(summary['deletedGoals'], 1);
    expect(summary['keptGoals'], 1);

    final u1Goals = await db.query('goals', where: 'userId = ?', whereArgs: [u1]);
    expect(u1Goals.length, 1);
    expect(u1Goals.first['id'], 'g_2027');

    // Other user untouched
    final u2Tasks = await db.query('tasks', where: 'userId = ?', whereArgs: [u2]);
    final u2Goals = await db.query('goals', where: 'userId = ?', whereArgs: [u2]);
    expect(u2Tasks.length, 1);
    expect(u2Goals.length, 1);

    await db.close();
  });
}
