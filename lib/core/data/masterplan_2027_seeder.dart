import 'package:memento/core/database/database_helper.dart';

enum GoalHorizon {
  active2027('active_2027'),
  stretch2027('stretch_2027'),
  longTermVision('long_term_vision'),
  deferredSeparate('deferred_separate');

  final String value;
  const GoalHorizon(this.value);

  bool get isPenaltyEligible =>
      this == GoalHorizon.active2027 || this == GoalHorizon.stretch2027;
}

class MasterplanCategorySpec {
  final String id;
  final String title;
  final String description;
  final GoalHorizon horizon;
  final double targetValue;
  final String unit;
  final DateTime? deadline;
  final bool hasComplianceBlocker;

  const MasterplanCategorySpec({
    required this.id,
    required this.title,
    required this.description,
    required this.horizon,
    this.targetValue = 100,
    this.unit = '%',
    this.deadline,
    this.hasComplianceBlocker = false,
  });
}

class Masterplan2027Seeder {
  Masterplan2027Seeder._();

  static const double signalFoundryCompanyTargetUsd = 100000.0;
  static const double personalStretchTarget = 1000000.0;
  static const String uaeComplianceBlockerText =
      'BLOCKER: Resolve and document the existing Indian bank restriction and any '
      'associated cybercrime/police inquiry through proper legal and banking channels '
      'before UAE incorporation or fund-transfer decisions.';

  static final List<MasterplanCategorySpec> categories = [
    MasterplanCategorySpec(
      id: 'mp_2027_01_personal',
      title: '1. Personal Life & Self-Development',
      description: 'Build a life where relationships are a choice, not a dependency.',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_02_faith',
      title: '2. Faith, Deen & Spirituality (Umrah Feb 2027)',
      description: 'Umrah — February 2027, 5 daily Salah consistency, Quran & halal business.',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 2, 28),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_03_family',
      title: '3. Family & Parents (Dar Ziya & Qasr Aafaq)',
      description: 'Family security, apartment-to-bungalow upgrade; Dar Ziya & Qasr Aafaq long-term.',
      horizon: GoalHorizon.longTermVision,
      deadline: DateTime(2030, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_04_health',
      title: '4. Health, Fitness & Physical Appearance',
      description: '~175 cm, 69 kg, 1,800 kcal initial fat-loss target (reassess against progress).',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_05_education',
      title: '5. Education & Academic Achievements (BCA 9.5+ GPA)',
      description: 'LJ University BCA Sem 5 & 6 GPA >= 9.5, zero backlogs, on-time practicals.',
      horizon: GoalHorizon.active2027,
      targetValue: 9.5,
      unit: 'GPA',
      deadline: DateTime(2027, 6, 30),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_06_signalfoundry',
      title: '6. SignalFoundry — International Engineering (\$100,000)',
      description: 'signalfoundry.tech • 5-10 clients, 2-3 recurring contracts, 3-5 contributors, UAE incorporation.',
      horizon: GoalHorizon.active2027,
      targetValue: signalFoundryCompanyTargetUsd,
      unit: 'USD',
      deadline: DateTime(2027, 12, 31),
      hasComplianceBlocker: true,
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_07_vela',
      title: '7. Vela — AI Agent Operations Platform',
      description: 'Control plane for production AI agents: 3-5 design partners, 2+ paying customers.',
      horizon: GoalHorizon.active2027,
      targetValue: 5,
      unit: 'partners',
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_08_signalos',
      title: '8. SignalOS — Lead Intelligence & Sales Ops',
      description: 'Enrichment, scoring, 3/5/7-day follow-up, Zoho integration, CEO Command Center.',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_09_signaldesk',
      title: '9. SignalDesk — Digital Second Brain',
      description: 'Auth stability, SQLite persistence, offline-first sync, notifications, analytics.',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_10_gourmet',
      title: '10. Premium Imported Gourmet Boutique (Ahmedabad)',
      description: 'Separate capital track (non-penalized): chocolates, dates, specialty foods.',
      horizon: GoalHorizon.deferredSeparate,
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_11_finance',
      title: '11. Financial Independence & 1M Stretch Target',
      description: '6-month personal reserve, 3-6 month business reserve, 1,000,000 personal stretch by Dec 31, 2027.',
      horizon: GoalHorizon.stretch2027,
      targetValue: personalStretchTarget,
      unit: 'INR',
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_12_lifestyle',
      title: '12. Cars, Superbikes & Luxury Lifestyle',
      description: 'BMW M4 Competition (Isle of Man Green), Land Rover Defender, Superbike.',
      horizon: GoalHorizon.longTermVision,
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_13_travel',
      title: '13. International Travel & Experiences',
      description: '3-4 international trips in 2027 (priority: UAE incorporation & client markets).',
      horizon: GoalHorizon.active2027,
      targetValue: 4,
      unit: 'trips',
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_14_social',
      title: '14. Social Media & Stealth Personal Presence',
      description: 'Something significant is being built. The results will speak later.',
      horizon: GoalHorizon.active2027,
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_15_skills',
      title: '15. Skills & Professional Development (12 Tracks)',
      description: '12 skill tracks + 4-6 substantial learning projects.',
      horizon: GoalHorizon.active2027,
      targetValue: 6,
      unit: 'projects',
      deadline: DateTime(2027, 12, 31),
    ),
    MasterplanCategorySpec(
      id: 'mp_2027_16_beyond',
      title: '16. Long-Term Vision Beyond 2027',
      description: 'Global SignalFoundry, multi-product suite, Dar Ziya, Qasr Aafaq. Marriage timeline not before 2032.',
      horizon: GoalHorizon.longTermVision,
    ),
  ];

  /// Idempotently seeds all 16 categories into `goals` for [userId].
  static Future<int> seedIdempotent(String userId) async {
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    int inserted = 0;

    for (final cat in categories) {
      final goalId = '${cat.id}_$userId';
      final existing = await db.query(
        'goals',
        where: 'id = ?',
        whereArgs: [goalId],
      );
      if (existing.isEmpty) {
        await db.insert('goals', {
          'id': goalId,
          'title': cat.title,
          'description': '[${cat.horizon.value}] ${cat.description}',
          'targetValue': cat.targetValue,
          'currentValue': 0.0,
          'unit': cat.unit,
          'startDate': now,
          'deadline': cat.deadline?.millisecondsSinceEpoch,
          'status': 'active',
          'createdAt': now,
          'updatedAt': now,
          'userId': userId,
        });
        inserted++;
      }
    }
    return inserted;
  }
}
