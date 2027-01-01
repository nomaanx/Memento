import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

class JanuaryWorkstreamSpec {
  final String id;
  final String workstream;
  final double targetHours;
  final int priorityOrder;
  final String category;
  final String outcomeNote;
  final List<JanuaryActivitySpec> activities;

  const JanuaryWorkstreamSpec({
    required this.id,
    required this.workstream,
    required this.targetHours,
    required this.priorityOrder,
    required this.category,
    required this.outcomeNote,
    this.activities = const [],
  });
}

class JanuaryActivitySpec {
  final String id;
  final String activityName;
  final double targetHours;

  const JanuaryActivitySpec({
    required this.id,
    required this.activityName,
    required this.targetHours,
  });
}

class JanuaryWeeklyTargetSpec {
  final String id;
  final String weekLabel;
  final String startDate;
  final String endDate;
  final String mainOutcome;

  const JanuaryWeeklyTargetSpec({
    required this.id,
    required this.weekLabel,
    required this.startDate,
    required this.endDate,
    required this.mainOutcome,
  });
}

class January2027PlanSeeder {
  January2027PlanSeeder._();

  static const String monthKey = '2027-01';
  static const double totalTargetHours = 352.0;
  static const double businessProductTargetHours = 312.0;
  static const double bcaTargetHours = 40.0;
  static const int workingDaysCount = 26;

  static const List<String> protectedSundays = [
    '2027-01-03',
    '2027-01-10',
    '2027-01-17',
    '2027-01-24',
    '2027-01-31',
  ];

  static bool isProtectedSunday(DateTime date) {
    final key =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return protectedSundays.contains(key) || date.weekday == DateTime.sunday;
  }

  static String rotationForWeekday(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Vela';
      case DateTime.tuesday:
        return 'ERP';
      case DateTime.wednesday:
        return 'Atlas';
      case DateTime.thursday:
        return 'Vela';
      case DateTime.friday:
        return 'ERP / Relay';
      case DateTime.saturday:
        return 'Vela / Sentinel / Private systems';
      default:
        return 'Recovery Sunday (Protected)';
    }
  }

  static const List<JanuaryWorkstreamSpec> workstreams = [
    JanuaryWorkstreamSpec(
      id: 'ws_sf',
      workstream: 'SignalFoundry — business & services',
      targetHours: 150,
      priorityOrder: 1,
      category: 'business',
      outcomeNote: 'First paying international client',
      activities: [
        JanuaryActivitySpec(id: 'act_sf_1', activityName: 'Prospect research', targetHours: 25),
        JanuaryActivitySpec(id: 'act_sf_2', activityName: 'Personalised outreach', targetHours: 25),
        JanuaryActivitySpec(id: 'act_sf_3', activityName: 'Follow-ups', targetHours: 20),
        JanuaryActivitySpec(id: 'act_sf_4', activityName: 'Discovery calls', targetHours: 15),
        JanuaryActivitySpec(id: 'act_sf_5', activityName: 'Proposals & negotiations', targetHours: 15),
        JanuaryActivitySpec(id: 'act_sf_6', activityName: 'Demos & portfolio', targetHours: 15),
        JanuaryActivitySpec(id: 'act_sf_7', activityName: 'Engineering & delivery', targetHours: 15),
        JanuaryActivitySpec(id: 'act_sf_8', activityName: 'Ops, finance & docs', targetHours: 10),
        JanuaryActivitySpec(id: 'act_sf_9', activityName: 'Compliance follow-up', targetHours: 5),
        JanuaryActivitySpec(id: 'act_sf_10', activityName: 'Pipeline & perf review', targetHours: 5),
      ],
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_vela',
      workstream: 'Vela (Flagship Product)',
      targetHours: 90,
      priorityOrder: 2,
      category: 'product',
      outcomeNote: 'Design-partner ready MVP & ingestion reliability',
      activities: [
        JanuaryActivitySpec(id: 'act_vela_1', activityName: 'Architecture & platform', targetHours: 10),
        JanuaryActivitySpec(id: 'act_vela_2', activityName: 'Event ingestion & trace reliability', targetHours: 15),
        JanuaryActivitySpec(id: 'act_vela_3', activityName: 'Agent identity & integrations', targetHours: 10),
        JanuaryActivitySpec(id: 'act_vela_4', activityName: 'Policies & human approvals', targetHours: 10),
        JanuaryActivitySpec(id: 'act_vela_5', activityName: 'Cost tracking & budgets', targetHours: 8),
        JanuaryActivitySpec(id: 'act_vela_6', activityName: 'Security & tenant isolation', targetHours: 12),
        JanuaryActivitySpec(id: 'act_vela_7', activityName: 'SDK & external-agent testing', targetHours: 10),
        JanuaryActivitySpec(id: 'act_vela_8', activityName: 'Docs & onboarding', targetHours: 7),
        JanuaryActivitySpec(id: 'act_vela_9', activityName: 'Design-partner prep & outreach', targetHours: 8),
      ],
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_erp',
      workstream: 'Internal ERP (Legacy Internal System)',
      targetHours: 24,
      priorityOrder: 3,
      category: 'internal_system',
      outcomeNote: 'Phase 1 foundation (NO manufacturing/warehouse)',
      activities: [
        JanuaryActivitySpec(id: 'act_erp_1', activityName: 'Workflow mapping', targetHours: 4),
        JanuaryActivitySpec(id: 'act_erp_2', activityName: 'DB & architecture', targetHours: 4),
        JanuaryActivitySpec(id: 'act_erp_3', activityName: 'Auth & RBAC', targetHours: 3),
        JanuaryActivitySpec(id: 'act_erp_4', activityName: 'CRM & customers', targetHours: 3),
        JanuaryActivitySpec(id: 'act_erp_5', activityName: 'Project management', targetHours: 3),
        JanuaryActivitySpec(id: 'act_erp_6', activityName: 'Finance & invoicing foundation', targetHours: 3),
        JanuaryActivitySpec(id: 'act_erp_7', activityName: 'Workflow & approvals', targetHours: 2),
        JanuaryActivitySpec(id: 'act_erp_8', activityName: 'Testing & docs', targetHours: 2),
      ],
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_atlas',
      workstream: 'Atlas',
      targetHours: 18,
      priorityOrder: 4,
      category: 'product',
      outcomeNote: 'Buyer interviews, industry selection, narrow MVP plan',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_relay',
      workstream: 'Relay',
      targetHours: 10,
      priorityOrder: 5,
      category: 'product',
      outcomeNote: '1 useful workflow prototype',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_sentinel',
      workstream: 'Sentinel',
      targetHours: 4,
      priorityOrder: 6,
      category: 'product',
      outcomeNote: 'Competitor research & Vela overlap analysis',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_signalos',
      workstream: 'SignalOS',
      targetHours: 6,
      priorityOrder: 7,
      category: 'private_tool',
      outcomeNote: 'Internal lead-gen workflow maintenance',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_signaldesk',
      workstream: 'SignalDesk / Memento',
      targetHours: 6,
      priorityOrder: 8,
      category: 'private_tool',
      outcomeNote: 'Android, persistence & stability maintenance',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_reviews',
      workstream: 'Weekly & monthly management reviews',
      targetHours: 4,
      priorityOrder: 9,
      category: 'management',
      outcomeNote: '4 weekly reviews + Jan monthly review',
    ),
    JanuaryWorkstreamSpec(
      id: 'ws_bca',
      workstream: 'BCA academics (Protected)',
      targetHours: 40,
      priorityOrder: 10,
      category: 'education',
      outcomeNote: '9.5+ GPA Sem 5 & 6, zero backlogs',
    ),
  ];

  static const List<JanuaryWeeklyTargetSpec> weeklyTargets = [
    JanuaryWeeklyTargetSpec(
      id: 'jan_w1',
      weekLabel: 'Jan 1–2',
      startDate: '2027-01-01',
      endDate: '2027-01-02',
      mainOutcome: 'Set up pipeline, audit Vela and establish priorities',
    ),
    JanuaryWeeklyTargetSpec(
      id: 'jan_w2',
      weekLabel: 'Jan 4–9',
      startDate: '2027-01-04',
      endDate: '2027-01-09',
      mainOutcome: 'Heavy prospecting, outreach, Vela engineering',
    ),
    JanuaryWeeklyTargetSpec(
      id: 'jan_w3',
      weekLabel: 'Jan 11–16',
      startDate: '2027-01-11',
      endDate: '2027-01-16',
      mainOutcome: 'Discovery calls, proposals, Vela integrations & security',
    ),
    JanuaryWeeklyTargetSpec(
      id: 'jan_w4',
      weekLabel: 'Jan 18–23',
      startDate: '2027-01-18',
      endDate: '2027-01-23',
      mainOutcome: 'Sales conversion, ERP foundation, Atlas validation',
    ),
    JanuaryWeeklyTargetSpec(
      id: 'jan_w5',
      weekLabel: 'Jan 25–30',
      startDate: '2027-01-25',
      endDate: '2027-01-30',
      mainOutcome: 'Vela pilot prep, pipeline review & February plan',
    ),
  ];

  static Future<void> ensureTables(dynamic db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS monthly_workstream_targets (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        monthKey TEXT NOT NULL,
        workstream TEXT NOT NULL,
        targetHours REAL NOT NULL,
        loggedHours REAL NOT NULL DEFAULT 0,
        priorityOrder INTEGER NOT NULL,
        category TEXT NOT NULL,
        outcomeNote TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS monthly_activity_targets (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        monthKey TEXT NOT NULL,
        workstream TEXT NOT NULL,
        activityName TEXT NOT NULL,
        targetHours REAL NOT NULL,
        loggedHours REAL NOT NULL DEFAULT 0,
        deliveredOutput TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS monthly_hour_logs (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        monthKey TEXT NOT NULL,
        date TEXT NOT NULL,
        workstream TEXT NOT NULL,
        activityId TEXT,
        hours REAL NOT NULL,
        deliverableSummary TEXT NOT NULL,
        proofValue TEXT NOT NULL DEFAULT '',
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS january_weekly_targets (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        weekLabel TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        mainOutcome TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        evidence TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  static Future<void> seedIfNeeded(dynamic db, String userId) async {
    await db.transaction((txn) async {
      await ensureTables(txn);
      final existing = await txn.query(
        'monthly_workstream_targets',
        where: 'userId = ? AND monthKey = ?',
        whereArgs: [userId, monthKey],
        limit: 1,
      );
      if (existing.isNotEmpty) return;

      for (final ws in workstreams) {
        await txn.insert(
          'monthly_workstream_targets',
          {
            'id': '${userId}_${ws.id}',
            'userId': userId,
            'monthKey': monthKey,
            'workstream': ws.workstream,
            'targetHours': ws.targetHours,
            'loggedHours': 0.0,
            'priorityOrder': ws.priorityOrder,
            'category': ws.category,
            'outcomeNote': ws.outcomeNote,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        for (final act in ws.activities) {
          await txn.insert(
            'monthly_activity_targets',
            {
              'id': '${userId}_${act.id}',
              'userId': userId,
              'monthKey': monthKey,
              'workstream': ws.workstream,
              'activityName': act.activityName,
              'targetHours': act.targetHours,
              'loggedHours': 0.0,
              'deliveredOutput': '',
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }

      for (final wk in weeklyTargets) {
        await txn.insert(
          'january_weekly_targets',
          {
            'id': '${userId}_${wk.id}',
            'userId': userId,
            'weekLabel': wk.weekLabel,
            'startDate': wk.startDate,
            'endDate': wk.endDate,
            'mainOutcome': wk.mainOutcome,
            'status': 'pending',
            'evidence': '',
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  static Future<void> logHours({
    required dynamic db,
    required String userId,
    required String workstreamId,
    required String workstreamName,
    String? activityId,
    required double hours,
    required String deliverableSummary,
    String proofValue = '',
    DateTime? date,
  }) async {
    final now = date ?? DateTime.now();
    final dateStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await db.transaction((txn) async {
      await ensureTables(txn);
      await txn.insert('monthly_hour_logs', {
        'id': 'log_${now.microsecondsSinceEpoch}',
        'userId': userId,
        'monthKey': monthKey,
        'date': dateStr,
        'workstream': workstreamName,
        'activityId': activityId,
        'hours': hours,
        'deliverableSummary': deliverableSummary,
        'proofValue': proofValue,
        'createdAt': now.millisecondsSinceEpoch,
      });
      await txn.rawUpdate(
        'UPDATE monthly_workstream_targets SET loggedHours = loggedHours + ? WHERE id = ?',
        [hours, workstreamId],
      );
      if (activityId != null && activityId.isNotEmpty) {
        await txn.rawUpdate(
          'UPDATE monthly_activity_targets SET loggedHours = loggedHours + ?, deliveredOutput = ? WHERE id = ?',
          [hours, deliverableSummary, activityId],
        );
      }
    });
  }

  static Future<void> resetTracker(dynamic db, String userId) async {
    await db.transaction((txn) async {
      await ensureTables(txn);
      await txn.delete('monthly_hour_logs', where: 'userId = ? AND monthKey = ?', whereArgs: [userId, monthKey]);
      await txn.delete('monthly_activity_targets', where: 'userId = ? AND monthKey = ?', whereArgs: [userId, monthKey]);
      await txn.delete('monthly_workstream_targets', where: 'userId = ? AND monthKey = ?', whereArgs: [userId, monthKey]);
      await txn.delete('january_weekly_targets', where: 'userId = ?', whereArgs: [userId]);
    });
    await seedIfNeeded(db, userId);
  }
}
