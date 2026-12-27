class LeverageCalculator {
  LeverageCalculator._();

  static double computeLeverageScore({
    required double estimatedRevenueImpact,
    required double estimatedHours,
  }) {
    if (estimatedHours <= 0 || estimatedRevenueImpact <= 0) return 0.0;
    return estimatedRevenueImpact / estimatedHours;
  }
}

class EnergyLogEntry {
  final int energyScore;
  final double sleepHours;

  const EnergyLogEntry({required this.energyScore, required this.sleepHours});
}

class BurnoutGuard {
  BurnoutGuard._();

  /// Returns true if:
  /// - 2+ days in [recentEnergyLogs] have sleepHours < 6.0 OR energyScore <= 2, OR
  /// - 3+ consecutive days in [recentGateScores] have score < 6.5.
  static bool shouldTriggerMaintenanceMode({
    required List<EnergyLogEntry> recentEnergyLogs,
    required List<double> recentGateScores,
  }) {
    final lowEnergyDays = recentEnergyLogs
        .where((e) => e.sleepHours < 6.0 || e.energyScore <= 2)
        .length;
    if (lowEnergyDays >= 2) return true;

    int consecutiveLowGate = 0;
    for (final score in recentGateScores) {
      if (score < 6.5) {
        consecutiveLowGate++;
        if (consecutiveLowGate >= 3) return true;
      } else {
        consecutiveLowGate = 0;
      }
    }
    return false;
  }
}

class RunwayStats {
  final double target;
  final double closedRevenue;
  final double activePipeline;
  final double gapToTarget;
  final String priorityMode;

  const RunwayStats({
    required this.target,
    required this.closedRevenue,
    required this.activePipeline,
    required this.gapToTarget,
    required this.priorityMode,
  });
}

class RunwayCalculator {
  RunwayCalculator._();

  static RunwayStats compute({
    required double closedRevenue,
    required double activePipeline,
    required double requiredPaceByNow,
    double target = 1000000.0,
    double pipelineWeight = 0.5,
  }) {
    final closed = closedRevenue.clamp(0.0, target);
    final pipeline = activePipeline.clamp(0.0, (target - closed).clamp(0.0, target));
    final gap = (target - closed - pipeline).clamp(0.0, target);
    final weighted = closed + (pipeline * pipelineWeight);
    final mode = weighted < requiredPaceByNow
        ? 'Priority Mode: SELL (BDE / Outreach)'
        : 'Priority Mode: SHIP (Engineer / Delivery)';

    return RunwayStats(
      target: target,
      closedRevenue: closed,
      activePipeline: pipeline,
      gapToTarget: gap,
      priorityMode: mode,
    );
  }
}

class ProtectedWindow {
  final DateTime start;
  final DateTime end;

  const ProtectedWindow({required this.start, required this.end});
}

class ProtectedWindowUtils {
  ProtectedWindowUtils._();

  /// Defers non-urgent alerts falling inside a protected window to `window.end + 2m`.
  /// Urgent overrides bypass deferral.
  static DateTime resolveScheduleTime({
    required DateTime scheduledAt,
    required List<ProtectedWindow> protectedWindows,
    bool isUrgentOverride = false,
  }) {
    if (isUrgentOverride) return scheduledAt;
    for (final w in protectedWindows) {
      if (!scheduledAt.isBefore(w.start) && scheduledAt.isBefore(w.end)) {
        return w.end.add(const Duration(minutes: 2));
      }
    }
    return scheduledAt;
  }
}
