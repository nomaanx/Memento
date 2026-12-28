import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Light Mode (Warm Stone & Coral)
  static const Color lightBackground = Color(0xFFF7F5F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSecondarySurface = Color(0xFFEFECE6);
  static const Color lightBorder = Color(0xFFE4E2DC);
  static const Color lightPrimaryText = Color(0xFF141518);
  static const Color lightSecondaryText = Color(0xFF5C5F66);
  static const Color lightMutedText = Color(0xFF5C5F66);
  static const Color lightAccent = Color(0xFFE85D2A);
  static const Color lightSecondaryAccent = Color(0xFF141518);
  static const Color lightCyan = Color(0xFFE85D2A);

  // Dark Mode (Matte Charcoal & Coral)
  static const Color darkBackground = Color(0xFF111214);
  static const Color darkSecondary = Color(0xFF16181C);
  static const Color darkSurface = Color(0xFF1A1C20);
  static const Color darkElevatedSurface = Color(0xFF24262C);
  static const Color darkCard = Color(0xFF1A1C20);
  static const Color darkBorder = Color(0xFF2A2D34);
  static const Color darkPrimaryText = Color(0xFFF5F4F0);
  static const Color darkSecondaryText = Color(0xFF9CA0A8);
  static const Color darkMutedText = Color(0xFF9CA0A8);
  static const Color primaryAccent = Color(0xFFF06A38);
  static const Color secondaryAccent = Color(0xFFF5F4F0);
  static const Color cyanAccent = Color(0xFFF06A38);

  // Semantic Status Colors
  static const Color completed = Color(0xFF15803D);
  static const Color completedTintLight = Color(0xFFE8F5EE);
  static const Color completedTintDark = Color(0xFF142B20);

  static const Color highPriority = Color(0xFFB45309);
  static const Color highPriorityTintLight = Color(0xFFFEF3C7);
  static const Color highPriorityTintDark = Color(0xFF2D2212);

  static const Color urgent = Color(0xFFB91C1C);
  static const Color urgentTintLight = Color(0xFFFEE2E2);
  static const Color urgentTintDark = Color(0xFF2E1618);

  static const Color lowPriorityLight = Color(0xFF5C5F66);
  static const Color lowPriorityTintLight = Color(0xFFEFECE6);
  static const Color lowPriorityDark = Color(0xFF9CA0A8);
  static const Color lowPriorityTintDark = Color(0xFF24262C);

  // Legacy aliases for backward compatibility
  static const Color success = completed;
  static const Color warning = highPriority;
  static const Color error = urgent;
  static const Color lightSuccess = completed;
  static const Color lightWarning = highPriority;
  static const Color lightError = urgent;
  static const Color ledgerBorder = lightBorder;
}

@immutable
class MementoSemanticColors extends ThemeExtension<MementoSemanticColors> {
  final Color border;
  final Color secondaryCta;
  final Color completed;
  final Color completedTint;
  final Color highPriority;
  final Color highPriorityTint;
  final Color urgent;
  final Color urgentTint;
  final Color lowPriority;
  final Color lowPriorityTint;

  const MementoSemanticColors({
    required this.border,
    required this.secondaryCta,
    required this.completed,
    required this.completedTint,
    required this.highPriority,
    required this.highPriorityTint,
    required this.urgent,
    required this.urgentTint,
    required this.lowPriority,
    required this.lowPriorityTint,
  });

  static const light = MementoSemanticColors(
    border: AppColors.lightBorder,
    secondaryCta: AppColors.lightSecondaryAccent,
    completed: AppColors.completed,
    completedTint: AppColors.completedTintLight,
    highPriority: AppColors.highPriority,
    highPriorityTint: AppColors.highPriorityTintLight,
    urgent: AppColors.urgent,
    urgentTint: AppColors.urgentTintLight,
    lowPriority: AppColors.lowPriorityLight,
    lowPriorityTint: AppColors.lowPriorityTintLight,
  );

  static const dark = MementoSemanticColors(
    border: AppColors.darkBorder,
    secondaryCta: AppColors.secondaryAccent,
    completed: AppColors.completed,
    completedTint: AppColors.completedTintDark,
    highPriority: AppColors.highPriority,
    highPriorityTint: AppColors.highPriorityTintDark,
    urgent: AppColors.urgent,
    urgentTint: AppColors.urgentTintDark,
    lowPriority: AppColors.lowPriorityDark,
    lowPriorityTint: AppColors.lowPriorityTintDark,
  );

  @override
  MementoSemanticColors copyWith({
    Color? border,
    Color? secondaryCta,
    Color? completed,
    Color? completedTint,
    Color? highPriority,
    Color? highPriorityTint,
    Color? urgent,
    Color? urgentTint,
    Color? lowPriority,
    Color? lowPriorityTint,
  }) {
    return MementoSemanticColors(
      border: border ?? this.border,
      secondaryCta: secondaryCta ?? this.secondaryCta,
      completed: completed ?? this.completed,
      completedTint: completedTint ?? this.completedTint,
      highPriority: highPriority ?? this.highPriority,
      highPriorityTint: highPriorityTint ?? this.highPriorityTint,
      urgent: urgent ?? this.urgent,
      urgentTint: urgentTint ?? this.urgentTint,
      lowPriority: lowPriority ?? this.lowPriority,
      lowPriorityTint: lowPriorityTint ?? this.lowPriorityTint,
    );
  }

  @override
  MementoSemanticColors lerp(
    ThemeExtension<MementoSemanticColors>? other,
    double t,
  ) {
    if (other is! MementoSemanticColors) return this;
    return MementoSemanticColors(
      border: Color.lerp(border, other.border, t) ?? border,
      secondaryCta: Color.lerp(secondaryCta, other.secondaryCta, t) ?? secondaryCta,
      completed: Color.lerp(completed, other.completed, t) ?? completed,
      completedTint: Color.lerp(completedTint, other.completedTint, t) ?? completedTint,
      highPriority: Color.lerp(highPriority, other.highPriority, t) ?? highPriority,
      highPriorityTint: Color.lerp(highPriorityTint, other.highPriorityTint, t) ?? highPriorityTint,
      urgent: Color.lerp(urgent, other.urgent, t) ?? urgent,
      urgentTint: Color.lerp(urgentTint, other.urgentTint, t) ?? urgentTint,
      lowPriority: Color.lerp(lowPriority, other.lowPriority, t) ?? lowPriority,
      lowPriorityTint: Color.lerp(lowPriorityTint, other.lowPriorityTint, t) ?? lowPriorityTint,
    );
  }
}
