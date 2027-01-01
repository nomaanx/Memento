import 'package:memento/core/data/january_2027_plan_seeder.dart';

final DateTime kBlueprintStartDate = DateTime(2027, 1, 1);

class ScreenTimeBudgetState {
  final int baseMinutes;
  final int penaltyMinutes;
  final int effectiveCapMinutes;
  final int usedMinutes;
  final DateTime? lockedAt;
  final DateTime? unlockAt;
  final int? unlockAtElapsedMs;
  final int? lockBootCount;

  const ScreenTimeBudgetState({
    this.baseMinutes = 45,
    this.penaltyMinutes = 0,
    this.effectiveCapMinutes = 45,
    this.usedMinutes = 0,
    this.lockedAt,
    this.unlockAt,
    this.unlockAtElapsedMs,
    this.lockBootCount,
  });

  bool isLockedAt(DateTime now) {
    if (unlockAt == null) return false;
    return now.isBefore(unlockAt!);
  }

  /// Clock-tampering guard: if bootCount matches, require BOTH wall clock
  /// AND elapsedRealtime to pass unlock thresholds.
  bool isLockedWithTamperGuard({
    required int nowWallMs,
    required int nowElapsedMs,
    required int currentBootCount,
  }) {
    if (unlockAt == null) return false;
    final wallLocked = nowWallMs < unlockAt!.millisecondsSinceEpoch;
    if (lockBootCount != null &&
        unlockAtElapsedMs != null &&
        currentBootCount == lockBootCount) {
      final elapsedLocked = nowElapsedMs < unlockAtElapsedMs!;
      return wallLocked || elapsedLocked;
    }
    return wallLocked;
  }
}

class PenaltyEngine {
  PenaltyEngine._();

  static const int baseDailyInstagramMinutes = 45;
  static const int penaltyPerMissedItemMinutes = 5;
  static const Duration lockResetDuration = Duration(hours: 25);

  static const Set<String> _exemptStatuses = {
    'on_hold',
    'excused',
    'completed',
    'cancelled',
  };

  static const Set<String> _exemptHorizons = {
    'long_term_vision',
    'deferred_separate',
  };

  static bool isEnforcementActive({DateTime? now, bool testMode = false}) {
    if (testMode) return true;
    final current = now ?? DateTime.now();
    return !current.isBefore(kBlueprintStartDate);
  }

  static const Set<String> _exemptCategories = {
    'sleep',
    'prayer',
    'salah',
    'gym',
    'recovery',
    'family',
    'break',
  };

  static bool isPenaltyEligible({
    required String status,
    String horizon = 'active_2027',
    String category = 'task',
    DateTime? date,
  }) {
    if (date != null && January2027PlanSeeder.isProtectedSunday(date)) {
      return false;
    }
    if (_exemptStatuses.contains(status.toLowerCase())) return false;
    if (_exemptHorizons.contains(horizon.toLowerCase())) return false;
    if (_exemptCategories.contains(category.toLowerCase())) return false;
    return true;
  }

  static ScreenTimeBudgetState computeBudget({
    required int missedCount,
    required int usedMinutes,
    DateTime? now,
    bool testMode = false,
    int? nowElapsedMs,
    int? bootCount,
  }) {
    final current = now ?? DateTime.now();
    if (!isEnforcementActive(now: current, testMode: testMode)) {
      return ScreenTimeBudgetState(
        baseMinutes: baseDailyInstagramMinutes,
        penaltyMinutes: 0,
        effectiveCapMinutes: baseDailyInstagramMinutes,
        usedMinutes: usedMinutes,
      );
    }

    final penalty = (missedCount * penaltyPerMissedItemMinutes).clamp(0, 9999);
    final effectiveCap =
        (baseDailyInstagramMinutes - penalty).clamp(0, baseDailyInstagramMinutes);
    final shouldLock = usedMinutes >= effectiveCap;
    final unlockWall = shouldLock ? current.add(lockResetDuration) : null;

    return ScreenTimeBudgetState(
      baseMinutes: baseDailyInstagramMinutes,
      penaltyMinutes: penalty,
      effectiveCapMinutes: effectiveCap,
      usedMinutes: usedMinutes,
      lockedAt: shouldLock ? current : null,
      unlockAt: unlockWall,
      unlockAtElapsedMs: shouldLock && nowElapsedMs != null
          ? nowElapsedMs + lockResetDuration.inMilliseconds
          : null,
      lockBootCount: shouldLock ? bootCount : null,
    );
  }

  /// Midnight 00:00 IST rollover: resets daily counters WITHOUT clearing an active 25h lock.
  static ScreenTimeBudgetState rolloverDay(
    ScreenTimeBudgetState previous,
    DateTime now,
  ) {
    final stillLocked = previous.isLockedAt(now);
    return ScreenTimeBudgetState(
      baseMinutes: baseDailyInstagramMinutes,
      penaltyMinutes: 0,
      effectiveCapMinutes: baseDailyInstagramMinutes,
      usedMinutes: 0,
      lockedAt: stillLocked ? previous.lockedAt : null,
      unlockAt: stillLocked ? previous.unlockAt : null,
      unlockAtElapsedMs: stillLocked ? previous.unlockAtElapsedMs : null,
      lockBootCount: stillLocked ? previous.lockBootCount : null,
    );
  }

  /// Returns the highest-urgency pre-lock warning threshold (10, 5, or 1)
  /// that hasn't been sent today, or null.
  static int? nextPreLockWarningThreshold({
    required int remainingMinutes,
    required Set<int> sentThresholdsToday,
  }) {
    for (final t in const [1, 5, 10]) {
      if (remainingMinutes <= t &&
          remainingMinutes > 0 &&
          !sentThresholdsToday.contains(t)) {
        return t;
      }
    }
    return null;
  }
}

class WorkPassGuard {
  WorkPassGuard._();

  static const Duration passDuration = Duration(minutes: 5);
  static const int maxPassesPerWeek = 1;

  static bool canIssueWorkPass({
    required int usedThisWeek,
    required String reason,
  }) {
    return usedThisWeek < maxPassesPerWeek && reason.trim().isNotEmpty;
  }
}

class ReclaimedHoursCalculator {
  ReclaimedHoursCalculator._();

  static int computeReclaimedMinutes(List<int> dailyUsedMinutes) {
    return dailyUsedMinutes.fold<int>(
      0,
      (sum, used) => sum + (45 - used).clamp(0, 45),
    );
  }
}
