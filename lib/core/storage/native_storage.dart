import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';

import 'storage_adapter.dart';

class NativeStorageAdapter implements StorageAdapter {
  Database? _db;
  Database? get rawDb => _db;
  final int _version = 11;

  /// Executes [action] inside a real SQLite transaction on the underlying database.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    if (_db == null) await initialize();
    return _db!.transaction(action);
  }

  @override
  Future<void> initialize() async {
    if (_db != null) return;
    final docsDir = await getApplicationDocumentsDirectory();
    final path = join(docsDir.path, 'memento.db');
    final dbFile = File(path);
    final existedBeforeOpen = await dbFile.exists();
    final sizeBeforeOpen = existedBeforeOpen ? await dbFile.length() : 0;
    debugPrint(
      '[DB_DIAGNOSTIC] Opening SQLite database: path=$path, '
      'existed=$existedBeforeOpen, sizeBytes=$sizeBeforeOpen',
    );

    _db = await openDatabase(
      path,
      version: _version,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    try {
      final tables = await _db!.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
      );
      final counts = <String, int>{};
      for (final row in tables) {
        final name = row['name'] as String;
        final res = await _db!.rawQuery('SELECT COUNT(*) AS cnt FROM $name');
        counts[name] = (res.first['cnt'] as int?) ?? 0;
      }
      debugPrint('[DB_DIAGNOSTIC] Database opened. Table counts: $counts');
    } catch (e) {
      debugPrint('[DB_DIAGNOSTIC] Failed to read table counts: $e');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Shared table creation logic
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
        userId TEXT NOT NULL,
        FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE SET NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE local_users (
        uid TEXT PRIMARY KEY,
        displayName TEXT,
        email TEXT,
        photoUrl TEXT,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        lastSyncedAt INTEGER NOT NULL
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
    await db.execute('''
      CREATE TABLE events (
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
      CREATE TABLE documents (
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
      CREATE TABLE journal_entries (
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
    await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_userId ON focus_sessions (userId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_startTime ON focus_sessions (startTime)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_taskId ON focus_sessions (taskId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_focus_sessions_projectId ON focus_sessions (projectId)');
    await _createSignalOsTables(db);
    await _createTaskCompletionLogsTable(db);
    await _createFounderOsTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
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
    if (oldVersion < 5) {
      await _createSignalOsTables(db);
    }
    if (oldVersion < 6) {
      await _safeAddRoleTagColumn(db, 'tasks');
      await _safeAddRoleTagColumn(db, 'projects');
      await _safeAddRoleTagColumn(db, 'goals');
      await _createTaskCompletionLogsTable(db);
    }
    if (oldVersion < 7) {
      await _createFounderOsTables(db);
    }
    if (oldVersion < 8) {
      await _safeAddColumn(db, 'tasks', 'estimatedRevenueImpact REAL DEFAULT 0');
      await _safeAddColumn(db, 'tasks', 'estimatedHours REAL DEFAULT 1');
      await _safeAddColumn(db, 'projects', 'estimatedRevenueImpact REAL DEFAULT 0');
      await _safeAddColumn(db, 'projects', 'estimatedHours REAL DEFAULT 1');
      await _safeAddColumn(db, 'completion_gate_logs', "proofType TEXT DEFAULT 'none'");
      await _safeAddColumn(db, 'completion_gate_logs', 'proofValue TEXT');
      await _createFounderOsV8Tables(db);
    }
    if (oldVersion < 9) {
      await _safeAddColumn(db, 'revenue_entries', 'externalRefId TEXT');
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_revenue_entries_externalRefId ON revenue_entries (externalRefId) WHERE externalRefId IS NOT NULL',
      );
      for (final t in ['tasks', 'projects', 'goals']) {
        await _safeAddColumn(db, t, 'deletedAt TEXT');
        await _safeAddColumn(db, t, "syncState TEXT DEFAULT 'synced'");
        await _safeAddColumn(db, t, "workspaceId TEXT DEFAULT 'personal'");
        await _safeAddColumn(db, t, 'ownerId TEXT');
        await _safeAddColumn(db, t, 'assigneeLabel TEXT');
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS global_sync_outbox (
          idempotencyKey TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          entityType TEXT NOT NULL,
          entityId TEXT NOT NULL,
          operation TEXT NOT NULL,
          payloadJson TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          createdAt INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 10) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS screen_time_budget (
          date TEXT PRIMARY KEY,
          baseMinutes INTEGER NOT NULL DEFAULT 45,
          penaltyMinutes INTEGER NOT NULL DEFAULT 0,
          effectiveCapMinutes INTEGER NOT NULL DEFAULT 45,
          usedMinutes INTEGER NOT NULL DEFAULT 0,
          lockedAt TEXT,
          unlockAt TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS activity_ledger (
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          date TEXT NOT NULL,
          timestamp INTEGER NOT NULL,
          category TEXT NOT NULL,
          title TEXT NOT NULL,
          proofType TEXT,
          proofValue TEXT,
          status TEXT NOT NULL,
          penaltyMinutes INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS task_proofs (
          id TEXT PRIMARY KEY,
          taskId TEXT NOT NULL,
          proofType TEXT NOT NULL,
          proofValue TEXT NOT NULL,
          createdAt INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 11) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS work_passes (
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          weekKey TEXT NOT NULL,
          startedAt INTEGER NOT NULL,
          expiresAt INTEGER NOT NULL,
          reason TEXT NOT NULL,
          proofAttached INTEGER NOT NULL DEFAULT 0,
          proofValue TEXT
        )
      ''');
    }
  }

  Future<void> _safeAddColumn(Database db, String table, String columnDef) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {}
  }

  Future<void> _createFounderOsV8Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_energy_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        energyScore INTEGER NOT NULL,
        sleepHours REAL NOT NULL,
        deepWorkMinutes INTEGER NOT NULL DEFAULT 0,
        maintenanceModeTriggered INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL,
        UNIQUE(userId, date)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS decision_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        entityType TEXT NOT NULL,
        entityId TEXT,
        title TEXT NOT NULL,
        decision TEXT NOT NULL,
        reasoning TEXT NOT NULL,
        preMortemRisk TEXT NOT NULL,
        reviewDate INTEGER NOT NULL,
        outcomeNotes TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS weekly_memos (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        weekStartDate TEXT NOT NULL,
        revenueDelta REAL NOT NULL DEFAULT 0,
        requiredWeeklyPace REAL NOT NULL DEFAULT 0,
        missingMinutes INTEGER NOT NULL DEFAULT 0,
        biggestTimeSink TEXT,
        topWinsJson TEXT NOT NULL,
        unresolvedPenalties REAL NOT NULL DEFAULT 0,
        betsJson TEXT NOT NULL,
        narrativeText TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createFounderOsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS revenue_entries (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        productId TEXT,
        source TEXT NOT NULL,
        amount REAL NOT NULL,
        date INTEGER NOT NULL,
        notes TEXT,
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS completion_gate_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        entityType TEXT NOT NULL,
        entityId TEXT NOT NULL,
        roleTag TEXT NOT NULL,
        qaJson TEXT NOT NULL,
        score REAL NOT NULL,
        feedback TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS penalty_ledger (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        entityType TEXT NOT NULL,
        entityId TEXT NOT NULL,
        reason TEXT NOT NULL,
        amount REAL NOT NULL,
        unit TEXT NOT NULL,
        status TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        resolvedAt INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS routine_blocks (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        startMinutes INTEGER NOT NULL,
        durationMinutes INTEGER NOT NULL,
        isProtected INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS routine_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        blockId TEXT NOT NULL,
        date INTEGER NOT NULL,
        actualMinutes INTEGER NOT NULL,
        status TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS intel_feed_cache (
        id TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        url TEXT NOT NULL,
        source TEXT NOT NULL,
        summary TEXT,
        fetchedAt INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _safeAddRoleTagColumn(Database db, String table) async {
    try {
      await db.execute("ALTER TABLE $table ADD COLUMN roleTag TEXT DEFAULT 'CEO'");
    } catch (_) {
      // Column may already exist if created fresh
    }
  }

  Future<void> _createTaskCompletionLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS task_completion_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        taskId TEXT NOT NULL,
        roleTag TEXT NOT NULL,
        qaJson TEXT NOT NULL,
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_task_completion_logs_userId ON task_completion_logs (userId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_task_completion_logs_taskId ON task_completion_logs (taskId)',
    );
  }

  Future<void> _createSignalOsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS signalos_leads_cache (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        company TEXT NOT NULL,
        contact_name TEXT,
        email TEXT,
        source TEXT NOT NULL,
        profile_url TEXT,
        icp_score INTEGER NOT NULL DEFAULT 0,
        email_verified INTEGER NOT NULL DEFAULT 0,
        timezone TEXT,
        status TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS signalos_proposals_cache (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        lead_id TEXT NOT NULL,
        mailbox TEXT NOT NULL,
        subject TEXT NOT NULL,
        body TEXT NOT NULL,
        sla_expires_at INTEGER,
        status TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS signalos_outbox (
        idempotency_key TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        endpoint TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_signalos_leads_userId ON signalos_leads_cache (userId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_signalos_proposals_userId ON signalos_proposals_cache (userId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_signalos_outbox_userId ON signalos_outbox (userId)');
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    await _db!.execute(sql, arguments);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    return await _db!.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values) async {
    return await _db!.insert(table, values);
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    return await _db!.update(table, values, where: where, whereArgs: whereArgs);
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    return await _db!.delete(table, where: where, whereArgs: whereArgs);
  }
}

StorageAdapter getStorageAdapter() => NativeStorageAdapter();
