import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/discipline/penalty_engine.dart';

void main() {
  group('Hardening Upgrades', () {
    test('pre-2027-01-01 guard prevents premature penalties unless testMode is true', () {
      final pre2027 = DateTime(2026, 12, 31, 12, 0);
      final preBudget = PenaltyEngine.computeBudget(
        missedCount: 3,
        usedMinutes: 10,
        now: pre2027,
      );
      expect(preBudget.penaltyMinutes, 0);
      expect(preBudget.effectiveCapMinutes, 45);
      expect(preBudget.lockedAt, isNull);

      final testModeBudget = PenaltyEngine.computeBudget(
        missedCount: 3,
        usedMinutes: 30,
        now: pre2027,
        testMode: true,
      );
      expect(testModeBudget.penaltyMinutes, 15);
      expect(testModeBudget.effectiveCapMinutes, 30);
      expect(testModeBudget.lockedAt, isNotNull);
    });

    test('clock-tampering guard defeats forward wall-clock jump via elapsedRealtime', () {
      final jan1 = DateTime(2027, 1, 1, 10, 0);
      final locked = PenaltyEngine.computeBudget(
        missedCount: 0,
        usedMinutes: 45,
        now: jan1,
        nowElapsedMs: 100000,
        bootCount: 5,
      );

      // User jumps wall clock forward 30 hours, but elapsedRealtime only moved 1 hour
      final jumpedWallMs = jan1.add(const Duration(hours: 30)).millisecondsSinceEpoch;
      final realElapsedMs = 100000 + const Duration(hours: 1).inMilliseconds;
      expect(
        locked.isLockedWithTamperGuard(
          nowWallMs: jumpedWallMs,
          nowElapsedMs: realElapsedMs,
          currentBootCount: 5,
        ),
        isTrue,
      );
    });

    test('00:00 IST rollover resets daily counters while preserving active 25h lock', () {
      final jan1Night = DateTime(2027, 1, 1, 22, 0);
      final locked = PenaltyEngine.computeBudget(
        missedCount: 1,
        usedMinutes: 40,
        now: jan1Night,
      );
      final jan2Midnight = DateTime(2027, 1, 2, 0, 1);
      final rolled = PenaltyEngine.rolloverDay(locked, jan2Midnight);
      expect(rolled.usedMinutes, 0);
      expect(rolled.penaltyMinutes, 0);
      expect(rolled.effectiveCapMinutes, 45);
      expect(rolled.isLockedAt(jan2Midnight), isTrue);
    });

    test('pre-lock warning deduplication at 10m, 5m, 1m', () {
      final sent = <int>{};
      expect(
        PenaltyEngine.nextPreLockWarningThreshold(remainingMinutes: 10, sentThresholdsToday: sent),
        10,
      );
      sent.add(10);
      expect(
        PenaltyEngine.nextPreLockWarningThreshold(remainingMinutes: 10, sentThresholdsToday: sent),
        isNull,
      );
      expect(
        PenaltyEngine.nextPreLockWarningThreshold(remainingMinutes: 5, sentThresholdsToday: sent),
        5,
      );
      sent.add(5);
      expect(
        PenaltyEngine.nextPreLockWarningThreshold(remainingMinutes: 1, sentThresholdsToday: sent),
        1,
      );
    });

    test('WorkPassGuard enforces max 1/week and ReclaimedHoursCalculator sums saved minutes', () {
      expect(WorkPassGuard.canIssueWorkPass(usedThisWeek: 0, reason: 'Client DM'), isTrue);
      expect(WorkPassGuard.canIssueWorkPass(usedThisWeek: 1, reason: 'Client DM'), isFalse);
      expect(ReclaimedHoursCalculator.computeReclaimedMinutes([0, 15, 45, 60]), 45 + 30 + 0 + 0);
    });
  });
}
