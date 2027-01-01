import 'package:memento/core/data/masterplan_2027_seeder.dart';
import 'package:memento/core/data/reset_and_seed_2027.dart';
import 'package:sqflite/sqflite.dart';

enum BlueprintTrack {
  nonNegotiable('non_negotiable'),
  businessService('business_service'),
  commercialProduct('commercial_product'),
  privateTool('private_tool'),
  internalCompanySystem('internal_company_system'),
  researchVenture('research_venture'),
  lifestyleVision('lifestyle_vision');

  final String value;
  const BlueprintTrack(this.value);
}

class BlueprintProjectSpec {
  final String id;
  final String name;
  final String description;
  final BlueprintTrack track;
  final GoalHorizon horizon;
  final int priorityRank;

  const BlueprintProjectSpec({
    required this.id,
    required this.name,
    required this.description,
    required this.track,
    required this.horizon,
    required this.priorityRank,
  });
}

class WeeklyOsFocus {
  final String dayName;
  final String primaryFocus;
  final String gymSplit;

  const WeeklyOsFocus({
    required this.dayName,
    required this.primaryFocus,
    required this.gymSplit,
  });
}

class Blueprint2027Seeder {
  Blueprint2027Seeder._();

  static const String blueprintVersion = '2027_complete_v2';

  /// Exact macro math: 4*P + 4*C + 9*F = 540 + 660 + 495 = 1,695 kcal (105 kcal gap vs 1,800 kcal target).
  static int computeMacroKcal({required int proteinG, required int carbsG, required int fatG}) =>
      (proteinG * 4) + (carbsG * 4) + (fatG * 9);

  static const List<String> priorityHierarchy = [
    '1. Allah, deen & religious responsibilities',
    '2. Health, sleep & physical fitness',
    '3. Parents & family responsibilities',
    '4. Education & academic performance (9.5+ GPA)',
    '5. SignalFoundry revenue & business establishment',
    '6. Commercial product development (Vela -> Atlas -> Relay -> Sentinel)',
    '7. Personal operating systems (SignalOS, SignalDesk)',
    '8. Additional business research (Gourmet Boutique)',
    '9. Financial independence & long-term assets',
  ];

  static const List<BlueprintProjectSpec> projects = [
    BlueprintProjectSpec(
      id: 'bp_sf_services',
      name: 'SignalFoundry — Engineering Services',
      description: 'We build systems that run businesses. 5-10 clients, 2-3 recurring, \$100K stretch.',
      track: BlueprintTrack.businessService,
      horizon: GoalHorizon.active2027,
      priorityRank: 5,
    ),
    BlueprintProjectSpec(
      id: 'bp_p01_vela',
      name: 'P01 — Vela (AI Agent Control Plane)',
      description: '16-week completion plan: 3-5 design partners, 2+ paying customers.',
      track: BlueprintTrack.commercialProduct,
      horizon: GoalHorizon.active2027,
      priorityRank: 6,
    ),
    BlueprintProjectSpec(
      id: 'bp_p02_atlas',
      name: 'P02 — Atlas (Enterprise Knowledge Intelligence)',
      description: '10 capabilities, buyer interviews, narrow MVP, external pilot.',
      track: BlueprintTrack.commercialProduct,
      horizon: GoalHorizon.active2027,
      priorityRank: 6,
    ),
    BlueprintProjectSpec(
      id: 'bp_p03_relay',
      name: 'P03 — Relay (Enterprise Workflow Orchestration)',
      description: 'Limited prototype: 1 workflow, 1 integration, retries/logs, failure test.',
      track: BlueprintTrack.commercialProduct,
      horizon: GoalHorizon.active2027,
      priorityRank: 6,
    ),
    BlueprintProjectSpec(
      id: 'bp_p04_sentinel',
      name: 'P04 — Sentinel (AI Security & Compliance)',
      description: 'Research stage only: interview 10-15 buyers, Vela overlap check.',
      track: BlueprintTrack.commercialProduct,
      horizon: GoalHorizon.active2027,
      priorityRank: 6,
    ),
    BlueprintProjectSpec(
      id: 'bp_priv_signalos',
      name: 'SignalOS (Private Founder Tool — <=30m/day)',
      description: 'Lead intelligence, scoring, 3/5/7-day follow-up, Zoho, CEO Command Center.',
      track: BlueprintTrack.privateTool,
      horizon: GoalHorizon.active2027,
      priorityRank: 7,
    ),
    BlueprintProjectSpec(
      id: 'bp_priv_signaldesk',
      name: 'SignalDesk / Memento (Private OS — <=20m/day)',
      description: 'Auth, offline-first SQLite, cloud sync, tasks, goals, analytics, voice AI.',
      track: BlueprintTrack.privateTool,
      horizon: GoalHorizon.active2027,
      priorityRank: 7,
    ),
    BlueprintProjectSpec(
      id: 'bp_gourmet',
      name: 'Gourmet Boutique — Ahmedabad (<=3h/week)',
      description: 'Deferred separate research venture (non-penalized): chocolates, dates, specialty.',
      track: BlueprintTrack.researchVenture,
      horizon: GoalHorizon.deferredSeparate,
      priorityRank: 8,
    ),
  ];

  static const List<String> december2027Criteria = [
    '1. 5 daily Salah & Quran consistency maintained',
    '2. February 2027 Umrah completed with worship-first focus',
    '3. 7-8h sleep & 7-day fitness split sustained',
    '4. Parents & family responsibilities honored daily',
    '5. LJ University BCA 9.5+ GPA & zero backlogs',
    '6. Financial/banking compliance blocker resolved & documented',
    '7. SignalFoundry 5-10 active B2B clients acquired',
    '8. SignalFoundry 2-3 recurring contracts signed',
    '9. SignalFoundry \$100,000 annual revenue target tracked',
    '10. Dubai Mainland incorporation evaluated/executed post-clearance',
    '11. P01 Vela production-ready with 3-5 design partners',
    '12. P01 Vela converted 2+ paying customers',
    '13. P02 Atlas validated & narrow MVP piloted',
    '14. P03 Relay 1-workflow prototype failure-tested',
    '15. P04 Sentinel 10-15 buyer research interviews completed',
    '16. SignalOS <=30m/day & SignalDesk <=20m/day discipline',
    '17. 6-month personal emergency reserve built',
    '18. 3-6 month business operating reserve built',
    '19. 3-4 international trips executed with purpose',
    '20. Disappear. Build. Improve. Return Stronger. — 2028 plan locked',
  ];

  static WeeklyOsFocus weeklyFocusForWeekday(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return const WeeklyOsFocus(
          dayName: 'Monday',
          primaryFocus: 'Vela · Sales · BCA',
          gymSplit: 'Push',
        );
      case DateTime.tuesday:
        return const WeeklyOsFocus(
          dayName: 'Tuesday',
          primaryFocus: 'Atlas · Acquisition · BCA',
          gymSplit: 'Pull',
        );
      case DateTime.wednesday:
        return const WeeklyOsFocus(
          dayName: 'Wednesday',
          primaryFocus: 'Vela · Delivery · Memento',
          gymSplit: 'Legs',
        );
      case DateTime.thursday:
        return const WeeklyOsFocus(
          dayName: 'Thursday',
          primaryFocus: 'Relay · Acquisition · BCA',
          gymSplit: 'Upper',
        );
      case DateTime.friday:
        return const WeeklyOsFocus(
          dayName: 'Friday',
          primaryFocus: 'Vela/Atlas Testing · Delivery · Financial/Tech Review',
          gymSplit: 'Lower',
        );
      case DateTime.saturday:
        return const WeeklyOsFocus(
          dayName: 'Saturday',
          primaryFocus: 'Memento · SignalOS · Gourmet (2-3h) · BCA',
          gymSplit: 'Cardio/Core/Mobility',
        );
      case DateTime.sunday:
      default:
        return const WeeklyOsFocus(
          dayName: 'Sunday',
          primaryFocus: 'Family · Faith · Recovery · Weekly Review · Next-Week Plan',
          gymSplit: 'Recovery',
        );
    }
  }

  static Future<ResetAndSeedResult> seedForOwner({
    required String userId,
    required String userEmail,
    Database? rawDatabaseOverride,
  }) async {
    return ResetAndSeed2027.execute(
      userId: userId,
      userEmail: userEmail,
      rawDatabaseOverride: rawDatabaseOverride,
    );
  }
}
