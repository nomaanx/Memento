class Target1MStats {
  final double targetAmount;
  final double currentRevenue;
  final int daysRemaining;
  final double requiredDailyRunRate;
  final double requiredWeeklyRunRate;
  final double requiredMonthlyRunRate;
  final double currentDailyPace;
  final double paceDelta;

  const Target1MStats({
    required this.targetAmount,
    required this.currentRevenue,
    required this.daysRemaining,
    required this.requiredDailyRunRate,
    required this.requiredWeeklyRunRate,
    required this.requiredMonthlyRunRate,
    required this.currentDailyPace,
    required this.paceDelta,
  });

  bool get isAhead => paceDelta >= 0;
}

class GateEvaluationResult {
  final double score;
  final String feedback;

  const GateEvaluationResult({required this.score, required this.feedback});

  bool get passed => score >= 7.0;
}

class FounderMetricsUtils {
  FounderMetricsUtils._();

  static Target1MStats compute1MTargetStats({
    required double currentRevenue,
    double targetAmount = 1000000.0,
    DateTime? now,
    DateTime? startDate,
  }) {
    final current = now ?? DateTime.now();
    final deadline = DateTime(2027, 12, 31, 23, 59, 59);
    final start = startDate ?? DateTime(2026, 12, 1);

    final daysRemaining = deadline.difference(current).inDays.clamp(1, 9999);
    final remainingRevenue = (targetAmount - currentRevenue).clamp(0.0, targetAmount);

    final requiredDaily = remainingRevenue / daysRemaining;
    final requiredWeekly = requiredDaily * 7.0;
    final requiredMonthly = requiredDaily * 30.0;

    final elapsedDays = current.difference(start).inDays.clamp(1, 9999);
    final currentDailyPace = currentRevenue / elapsedDays;
    final totalDays = deadline.difference(start).inDays.clamp(1, 9999);
    final expectedByNow = (targetAmount / totalDays) * elapsedDays;
    final paceDelta = currentRevenue - expectedByNow;

    return Target1MStats(
      targetAmount: targetAmount,
      currentRevenue: currentRevenue,
      daysRemaining: daysRemaining,
      requiredDailyRunRate: requiredDaily,
      requiredWeeklyRunRate: requiredWeekly,
      requiredMonthlyRunRate: requiredMonthly,
      currentDailyPace: currentDailyPace,
      paceDelta: paceDelta,
    );
  }

  /// Computes unaccounted minutes out of 24h (1440m) or 16h (960m) active capacity.
  static int computeMissingTimeMinutes({
    required int totalCapacityMinutes,
    required int accountedMinutes,
  }) {
    return (totalCapacityMinutes - accountedMinutes).clamp(0, totalCapacityMinutes);
  }

  /// Deterministic offline rubric scorer (0–10) for StrictCompletionGateSheet.
  /// Checks substance, concrete proof indicators (numbers, URLs, PRs, dates), and absence of vague excuses.
  static GateEvaluationResult evaluateAnswersOffline(List<String> answers) {
    if (answers.isEmpty) {
      return const GateEvaluationResult(
        score: 0.0,
        feedback: 'No answers provided. Provide concrete proof of completion.',
      );
    }

    double total = 0.0;
    final weaknesses = <String>[];
    final proofRegex = RegExp(r'(\d+|http|pr|test|build|commit|sent|booked|paid|₹|\$|%)', caseSensitive: false);
    final excuseRegex = RegExp(r'\b(later|maybe|soon|forgot|skipped|idk|n/a|none)\b', caseSensitive: false);

    for (int i = 0; i < answers.length; i++) {
      final a = answers[i].trim();
      double qScore = 0.0;
      if (a.length >= 12) qScore += 4.0;
      if (a.length >= 25) qScore += 2.0;
      if (proofRegex.hasMatch(a)) qScore += 4.0;
      if (excuseRegex.hasMatch(a)) qScore -= 3.0;
      qScore = qScore.clamp(0.0, 10.0);
      total += qScore;
      if (qScore < 7.0) {
        weaknesses.add('Q${i + 1} lacks measurable proof or specific outcome.');
      }
    }

    final avg = (total / answers.length);
    final feedback = avg >= 7.0
        ? 'Verified with concrete, measurable proof.'
        : weaknesses.join(' ');
    return GateEvaluationResult(score: avg, feedback: feedback);
  }
}
