// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_preferences.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationPreferences _$NotificationPreferencesFromJson(
  Map<String, dynamic> json,
) => _NotificationPreferences(
  pushEnabled: json['pushEnabled'] as bool? ?? true,
  emailEnabled: json['emailEnabled'] as bool? ?? true,
  taskReminders: json['taskReminders'] as bool? ?? true,
  upcomingDeadlines: json['upcomingDeadlines'] as bool? ?? true,
  overdueTasks: json['overdueTasks'] as bool? ?? true,
  goalMilestones: json['goalMilestones'] as bool? ?? true,
  dailySummary: json['dailySummary'] as bool? ?? false,
  reminderLeadTimeMinutes:
      (json['reminderLeadTimeMinutes'] as num?)?.toInt() ?? 15,
  preferredDailySummaryTime:
      json['preferredDailySummaryTime'] as String? ?? '09:00',
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$NotificationPreferencesToJson(
  _NotificationPreferences instance,
) => <String, dynamic>{
  'pushEnabled': instance.pushEnabled,
  'emailEnabled': instance.emailEnabled,
  'taskReminders': instance.taskReminders,
  'upcomingDeadlines': instance.upcomingDeadlines,
  'overdueTasks': instance.overdueTasks,
  'goalMilestones': instance.goalMilestones,
  'dailySummary': instance.dailySummary,
  'reminderLeadTimeMinutes': instance.reminderLeadTimeMinutes,
  'preferredDailySummaryTime': instance.preferredDailySummaryTime,
  'updatedAt': instance.updatedAt?.toIso8601String(),
};
