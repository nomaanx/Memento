import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_preferences.freezed.dart';
part 'notification_preferences.g.dart';

@freezed
abstract class NotificationPreferences with _$NotificationPreferences {
  const factory NotificationPreferences({
    @Default(true) bool pushEnabled,
    @Default(true) bool emailEnabled,
    @Default(true) bool taskReminders,
    @Default(true) bool upcomingDeadlines,
    @Default(true) bool overdueTasks,
    @Default(true) bool goalMilestones,
    @Default(false) bool dailySummary,
    @Default(15) int reminderLeadTimeMinutes,
    @Default('09:00') String preferredDailySummaryTime,
    DateTime? updatedAt,
  }) = _NotificationPreferences;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      _$NotificationPreferencesFromJson(json);

  factory NotificationPreferences.defaultPreferences() =>
      const NotificationPreferences();
}
