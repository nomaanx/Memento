import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/command_center/domain/founder_os_engines.dart';

void main() {
  group('LeverageCalculator', () {
    test('computes revenue per hour and guards zero hours', () {
      expect(
        LeverageCalculator.computeLeverageScore(
          estimatedRevenueImpact: 25000,
          estimatedHours: 2,
        ),
        12500.0,
      );
      expect(
        LeverageCalculator.computeLeverageScore(
          estimatedRevenueImpact: 25000,
          estimatedHours: 0,
        ),
        0.0,
      );
    });
  });

  group('BurnoutGuard', () {
    test('triggers Maintenance Mode on 2 low-sleep/energy days', () {
      expect(
        BurnoutGuard.shouldTriggerMaintenanceMode(
          recentEnergyLogs: const [
            EnergyLogEntry(energyScore: 2, sleepHours: 7.0),
            EnergyLogEntry(energyScore: 4, sleepHours: 5.5),
          ],
          recentGateScores: const [8.0, 8.5],
        ),
        isTrue,
      );
    });

    test('triggers Maintenance Mode on 3 consecutive gate scores < 6.5', () {
      expect(
        BurnoutGuard.shouldTriggerMaintenanceMode(
          recentEnergyLogs: const [
            EnergyLogEntry(energyScore: 4, sleepHours: 7.5),
          ],
          recentGateScores: const [6.0, 5.5, 6.2],
        ),
        isTrue,
      );
    });
  });

  group('RunwayCalculator', () {
    test('computes Closed, Pipeline, Gap and SELL vs SHIP mode', () {
      final sell = RunwayCalculator.compute(
        closedRevenue: 100000,
        activePipeline: 100000,
        requiredPaceByNow: 250000,
      );
      expect(sell.gapToTarget, 800000);
      expect(sell.priorityMode, contains('SELL'));

      final ship = RunwayCalculator.compute(
        closedRevenue: 300000,
        activePipeline: 200000,
        requiredPaceByNow: 250000,
      );
      expect(ship.priorityMode, contains('SHIP'));
    });
  });

  group('ProtectedWindowUtils', () {
    test('defers non-urgent alerts to window end + 2m, allows urgent overrides', () {
      final start = DateTime(2026, 12, 28, 13, 0);
      final end = DateTime(2026, 12, 28, 13, 20);
      final alert = DateTime(2026, 12, 28, 13, 10);

      final deferred = ProtectedWindowUtils.resolveScheduleTime(
        scheduledAt: alert,
        protectedWindows: [ProtectedWindow(start: start, end: end)],
      );
      expect(deferred, DateTime(2026, 12, 28, 13, 22));

      final urgent = ProtectedWindowUtils.resolveScheduleTime(
        scheduledAt: alert,
        protectedWindows: [ProtectedWindow(start: start, end: end)],
        isUrgentOverride: true,
      );
      expect(urgent, alert);
    });
  });
}
