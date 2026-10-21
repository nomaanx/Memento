enum InsightSeverity {
  info,
  positive,
  warning,
  suggestion,
}

enum InsightCategory {
  consistency,
  focusTrend,
  taskCarryover,
  projectAttention,
  focusDistribution,
  estimationAccuracy,
  goalProgress,
  weeklyReflection,
}

class ProductivityInsight {
  final String id;
  final InsightCategory category;
  final String title;
  final String explanation;
  final String evidence;
  final String recommendation;
  final InsightSeverity severity;
  final String? suggestedActionRoute;
  final String? suggestedActionLabel;
  final String applicablePeriod;
  final DateTime generatedAt;

  const ProductivityInsight({
    required this.id,
    required this.category,
    required this.title,
    required this.explanation,
    required this.evidence,
    required this.recommendation,
    required this.severity,
    this.suggestedActionRoute,
    this.suggestedActionLabel,
    required this.applicablePeriod,
    required this.generatedAt,
  });
}
