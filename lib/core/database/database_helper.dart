import 'package:sqflite/sqflite.dart';
// ignore: unnecessary_import
import 'package:memento/core/storage/native_storage.dart' show NativeStorageAdapter;
import 'package:memento/core/storage/storage_adapter.dart';
import 'package:memento/core/storage/storage.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  StorageAdapter? _adapter;
  Future<StorageAdapter>? _initFuture;

  Future<StorageAdapter> get database async {
    if (_adapter != null) return _adapter!;

    _initFuture ??= _init();
    return await _initFuture!;
  }

  Future<StorageAdapter> _init() async {
    final adapter = getStorageAdapter();
    await adapter.initialize();
    _adapter = adapter;
    return adapter;
  }

  /// Safely purges all non-2027 workspace data for [userId] inside a single
  /// SQLite transaction, preserving 2027 goals, `users`, and other accounts.
  static Future<Map<String, int>> purgeTo2027GoalsOnly(
    String userId, {
    Database? rawDatabaseOverride,
  }) async {
    final adapter = rawDatabaseOverride == null
        ? await instance.database
        : null;
    final db =
        rawDatabaseOverride ??
        (adapter is NativeStorageAdapter ? adapter.rawDb : null);

    final start2027 = DateTime(2027, 1, 1).millisecondsSinceEpoch;
    final end2027 = DateTime(
      2027,
      12,
      31,
      23,
      59,
      59,
      999,
    ).millisecondsSinceEpoch;

    if (db != null) {
      return await db.transaction<Map<String, int>>((txn) async {
        final allGoals = await txn.query(
          'goals',
          where: 'userId = ?',
          whereArgs: [userId],
        );

        final keptGoalIds = <String>[];
        for (final g in allGoals) {
          final id = g['id'] as String;
          final title = (g['title'] as String? ?? '').toLowerCase();
          final desc = (g['description'] as String? ?? '').toLowerCase();
          final deadline = g['deadline'] as int?;
          final is2027Deadline =
              deadline != null && deadline >= start2027 && deadline <= end2027;
          if (is2027Deadline ||
              title.contains('2027') ||
              desc.contains('2027')) {
            keptGoalIds.add(id);
          }
        }

        final deletedFocus = await txn.delete(
          'focus_sessions',
          where: 'userId = ?',
          whereArgs: [userId],
        );
        final deletedTasks = await txn.delete(
          'tasks',
          where: 'userId = ?',
          whereArgs: [userId],
        );
        final deletedProjects = await txn.delete(
          'projects',
          where: 'userId = ?',
          whereArgs: [userId],
        );
        final deletedNotes = await txn.delete(
          'notes',
          where: 'userId = ?',
          whereArgs: [userId],
        );
        final deletedJournal = await txn.delete(
          'journal_entries',
          where: 'userId = ?',
          whereArgs: [userId],
        );
        final deletedEvents = await txn.delete(
          'events',
          where: 'userId = ?',
          whereArgs: [userId],
        );

        int deletedGoals = 0;
        if (keptGoalIds.isEmpty) {
          deletedGoals = await txn.delete(
            'goals',
            where: 'userId = ?',
            whereArgs: [userId],
          );
        } else {
          final placeholders = List.filled(keptGoalIds.length, '?').join(',');
          deletedGoals = await txn.delete(
            'goals',
            where: 'userId = ? AND id NOT IN ($placeholders)',
            whereArgs: [userId, ...keptGoalIds],
          );
        }

        return {
          'deletedProjects': deletedProjects,
          'deletedTasks': deletedTasks,
          'deletedNotes': deletedNotes,
          'deletedJournal': deletedJournal,
          'deletedEvents': deletedEvents,
          'deletedFocus': deletedFocus,
          'deletedGoals': deletedGoals,
          'keptGoals': keptGoalIds.length,
        };
      });
    }

    // Fallback for WebStorageAdapter
    final allGoals = await adapter!.query(
      'goals',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final keptGoalIds = <String>{};
    for (final g in allGoals) {
      final id = g['id'] as String;
      final title = (g['title'] as String? ?? '').toLowerCase();
      final desc = (g['description'] as String? ?? '').toLowerCase();
      final deadline = g['deadline'] as int?;
      final is2027Deadline =
          deadline != null && deadline >= start2027 && deadline <= end2027;
      if (is2027Deadline || title.contains('2027') || desc.contains('2027')) {
        keptGoalIds.add(id);
      }
    }

    final deletedFocus = await adapter.delete(
      'focus_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final deletedTasks = await adapter.delete(
      'tasks',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final deletedProjects = await adapter.delete(
      'projects',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final deletedNotes = await adapter.delete(
      'notes',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final deletedJournal = await adapter.delete(
      'journal_entries',
      where: 'userId = ?',
      whereArgs: [userId],
    );
    final deletedEvents = await adapter.delete(
      'events',
      where: 'userId = ?',
      whereArgs: [userId],
    );

    int deletedGoals = 0;
    for (final g in allGoals) {
      final id = g['id'] as String;
      if (!keptGoalIds.contains(id)) {
        deletedGoals += await adapter.delete(
          'goals',
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    return {
      'deletedProjects': deletedProjects,
      'deletedTasks': deletedTasks,
      'deletedNotes': deletedNotes,
      'deletedJournal': deletedJournal,
      'deletedEvents': deletedEvents,
      'deletedFocus': deletedFocus,
      'deletedGoals': deletedGoals,
      'keptGoals': keptGoalIds.length,
    };
  }
}
