import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:memento/core/data/masterplan_2027_seeder.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/storage/native_storage.dart';

const String kOwnerEmail = 'nomanshaikh0998@gmail.com';
const String kResetSeedGuardKey = 'masterplan_seed_v2027_3';

class ResetAndSeedResult {
  final bool wiped;
  final bool seeded;
  final int goalsSeeded;
  final int tasksSeeded;
  final int routineBlocksSeeded;
  final String message;

  const ResetAndSeedResult({
    required this.wiped,
    required this.seeded,
    this.goalsSeeded = 0,
    this.tasksSeeded = 0,
    this.routineBlocksSeeded = 0,
    required this.message,
  });
}

class ResetAndSeed2027 {
  ResetAndSeed2027._();

  static const List<String> _allDataTables = [
    'task_completion_logs',
    'completion_gate_logs',
    'penalty_ledger',
    'revenue_entries',
    'routine_logs',
    'routine_blocks',
    'daily_energy_logs',
    'decision_logs',
    'weekly_memos',
    'focus_sessions',
    'events',
    'journal_entries',
    'notes',
    'tasks',
    'projects',
    'goals',
    'signalos_leads_cache',
    'signalos_proposals_cache',
    'signalos_outbox',
    'global_sync_outbox',
  ];

  /// Atomically wipes all local user-data tables, then seeds the 2027 Masterplan
  /// ONLY if [userEmail] == `nomanshaikh0998@gmail.com`.
  static Future<ResetAndSeedResult> execute({
    String? userId,
    String? userEmail,
    Database? rawDatabaseOverride,
  }) async {
    final email = (userEmail ?? FirebaseAuth.instance.currentUser?.email ?? '')
        .trim()
        .toLowerCase();
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

    final adapter = rawDatabaseOverride == null
        ? await DatabaseHelper.instance.database
        : null;
    final db = rawDatabaseOverride ??
        (adapter is NativeStorageAdapter ? adapter.rawDb : null);

    if (db != null) {
      await db.transaction((txn) async {
        for (final table in _allDataTables) {
          try {
            await txn.delete(table);
          } catch (_) {
            // Table may not exist on older test schemas
          }
        }
      });
    } else if (adapter != null) {
      for (final table in _allDataTables) {
        try {
          await adapter.delete(table);
        } catch (_) {}
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kResetSeedGuardKey, true);
    } catch (_) {}

    if (email != kOwnerEmail || uid.isEmpty) {
      return const ResetAndSeedResult(
        wiped: true,
        seeded: false,
        message:
            'Data wiped locally. Sign in as $kOwnerEmail to load your 2027 Masterplan.',
      );
    }

    int goalsSeeded = 0;
    int tasksSeeded = 0;
    int routineSeeded = 0;

    if (db != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((txn) async {
        // Seed Core Projects
        const coreProjects = [
          ('proj_signalfoundry', 'SignalFoundry — International Engineering', 'B2B AI & software systems (\$100,000 target)'),
          ('proj_vela', 'Vela — AI Agent Operations Platform', 'Control plane for production AI agents'),
          ('proj_signalos', 'SignalOS — Lead Intelligence & Sales Ops', 'Outbound enrichment, scoring & CEO Command Center'),
          ('proj_signaldesk', 'SignalDesk — Digital Second Brain', 'Personal 2027 execution OS'),
          ('proj_bca', 'Education — BCA at LJ University', '9.5+ GPA Semesters 5 & 6, zero backlogs'),
        ];
        for (final p in coreProjects) {
          await txn.insert('projects', {
            'id': '${p.$1}_$uid',
            'name': p.$2,
            'description': p.$3,
            'priority': 'High',
            'progress': 0.0,
            'createdAt': now,
            'updatedAt': now,
            'userId': uid,
          });
        }

        for (final cat in Masterplan2027Seeder.categories) {
          final goalId = '${cat.id}_$uid';
          await txn.insert('goals', {
            'id': goalId,
            'title': cat.title,
            'description': '[${cat.horizon.value}] ${cat.description}',
            'targetValue': cat.targetValue,
            'currentValue': 0.0,
            'unit': cat.unit,
            'startDate': DateTime(2027, 1, 1).millisecondsSinceEpoch,
            'deadline': cat.deadline?.millisecondsSinceEpoch,
            'status': 'active',
            'createdAt': now,
            'updatedAt': now,
            'userId': uid,
          });
          goalsSeeded++;
        }

        // Seed 12 monthly milestone tasks (Jan 2027 - Dec 2027)
        const monthlyTitles = [
          'Jan 2027: Compliance clearance & SignalOS/SignalDesk stabilization',
          'Feb 2027: Umrah trip & first international paying client push',
          'Mar 2027: Q1 review, Vela hardening & Sem 5/6 coursework',
          'Apr 2027: UAE Mainland incorporation & Trip #2',
          'May 2027: Vela 3-5 design partners onboarded',
          'Jun 2027: SignalFoundry \$25K checkpoint & BCA exams',
          'Jul 2027: Convert 2+ Vela paying customers',
          'Aug 2027: Expand to 2-3 recurring contracts & onboard contributors',
          'Sep 2027: SignalFoundry \$55K checkpoint & Trip #3',
          'Oct 2027: Q4 enterprise close toward \$100K target',
          'Nov 2027: 6-mo personal & 3-6 mo business reserve check',
          'Dec 2027: Dec 31 annual audit & 1M stretch review',
        ];
        for (int m = 1; m <= 12; m++) {
          final due = DateTime(2027, m, 15, 18, 0).millisecondsSinceEpoch;
          await txn.insert('tasks', {
            'id': 'mp_2027_m${m.toString().padLeft(2, '0')}_$uid',
            'title': monthlyTitles[m - 1],
            'priority': m <= 2 ? 'Urgent' : 'High',
            'status': 'pending',
            'dueDate': due,
            'createdAt': now,
            'updatedAt': now,
            'userId': uid,
          });
          tasksSeeded++;
        }

        // Seed key 2027 Events
        final keyEvents = [
          ('ev_umrah', 'Umrah — Makkah & Madinah', DateTime(2027, 2, 10, 9), DateTime(2027, 2, 20, 18)),
          ('ev_uae', 'UAE Mainland Incorporation Review', DateTime(2027, 4, 15, 10), DateTime(2027, 4, 15, 12)),
          ('ev_q3', 'Q3 SignalFoundry Revenue Checkpoint', DateTime(2027, 7, 15, 18), DateTime(2027, 7, 15, 19)),
          ('ev_q4', 'Q4 Annual 2027 Audit', DateTime(2027, 12, 31, 18), DateTime(2027, 12, 31, 20)),
        ];
        for (final ev in keyEvents) {
          await txn.insert('events', {
            'id': '${ev.$1}_$uid',
            'title': ev.$2,
            'startTime': ev.$3.millisecondsSinceEpoch,
            'endTime': ev.$4.millisecondsSinceEpoch,
            'createdAt': now,
            'updatedAt': now,
            'userId': uid,
          });
        }

        // Seed default 16h routine blocks
        const blocks = [
          ('Fajr Salah', 'salah', 300, 20, 1),
          ('Quran Recitation', 'quran', 330, 30, 1),
          ('SignalFoundry Deep Work', 'deep_work', 540, 180, 1),
          ('Dhuhr Salah', 'salah', 780, 20, 1),
          ('Asr Salah', 'salah', 990, 20, 1),
          ('Maghrib Salah', 'salah', 1095, 20, 1),
          ('Isha Salah', 'salah', 1200, 20, 1),
        ];
        for (int i = 0; i < blocks.length; i++) {
          final b = blocks[i];
          try {
            await txn.insert('routine_blocks', {
              'id': 'rb_2027_${i}_$uid',
              'userId': uid,
              'title': b.$1,
              'category': b.$2,
              'startMinutes': b.$3,
              'durationMinutes': b.$4,
              'isProtected': b.$5,
            });
            routineSeeded++;
          } catch (_) {}
        }
      });
    } else {
      goalsSeeded = await Masterplan2027Seeder.seedIdempotent(uid);
    }

    return ResetAndSeedResult(
      wiped: true,
      seeded: true,
      goalsSeeded: goalsSeeded,
      tasksSeeded: tasksSeeded,
      routineBlocksSeeded: routineSeeded,
      message:
          'Workspace reset & seeded for $kOwnerEmail ($goalsSeeded goals, $tasksSeeded monthly tasks).',
    );
  }
}
