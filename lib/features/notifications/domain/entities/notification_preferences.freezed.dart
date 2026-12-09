// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_preferences.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationPreferences {

 bool get pushEnabled; bool get emailEnabled; bool get taskReminders; bool get upcomingDeadlines; bool get overdueTasks; bool get goalMilestones; bool get dailySummary; int get reminderLeadTimeMinutes; String get preferredDailySummaryTime; DateTime? get updatedAt;
/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencesCopyWith<NotificationPreferences> get copyWith => _$NotificationPreferencesCopyWithImpl<NotificationPreferences>(this as NotificationPreferences, _$identity);

  /// Serializes this NotificationPreferences to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NotificationPreferences;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferences&&(identical(other.pushEnabled, _this.pushEnabled) || other.pushEnabled == _this.pushEnabled)&&(identical(other.emailEnabled, _this.emailEnabled) || other.emailEnabled == _this.emailEnabled)&&(identical(other.taskReminders, _this.taskReminders) || other.taskReminders == _this.taskReminders)&&(identical(other.upcomingDeadlines, _this.upcomingDeadlines) || other.upcomingDeadlines == _this.upcomingDeadlines)&&(identical(other.overdueTasks, _this.overdueTasks) || other.overdueTasks == _this.overdueTasks)&&(identical(other.goalMilestones, _this.goalMilestones) || other.goalMilestones == _this.goalMilestones)&&(identical(other.dailySummary, _this.dailySummary) || other.dailySummary == _this.dailySummary)&&(identical(other.reminderLeadTimeMinutes, _this.reminderLeadTimeMinutes) || other.reminderLeadTimeMinutes == _this.reminderLeadTimeMinutes)&&(identical(other.preferredDailySummaryTime, _this.preferredDailySummaryTime) || other.preferredDailySummaryTime == _this.preferredDailySummaryTime)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NotificationPreferences;
  return Object.hash(runtimeType,_this.pushEnabled,_this.emailEnabled,_this.taskReminders,_this.upcomingDeadlines,_this.overdueTasks,_this.goalMilestones,_this.dailySummary,_this.reminderLeadTimeMinutes,_this.preferredDailySummaryTime,_this.updatedAt);
}

@override
String toString() {
  final _this = this as NotificationPreferences;
  return 'NotificationPreferences(pushEnabled: ${_this.pushEnabled}, emailEnabled: ${_this.emailEnabled}, taskReminders: ${_this.taskReminders}, upcomingDeadlines: ${_this.upcomingDeadlines}, overdueTasks: ${_this.overdueTasks}, goalMilestones: ${_this.goalMilestones}, dailySummary: ${_this.dailySummary}, reminderLeadTimeMinutes: ${_this.reminderLeadTimeMinutes}, preferredDailySummaryTime: ${_this.preferredDailySummaryTime}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencesCopyWith<$Res>  {
  factory $NotificationPreferencesCopyWith(NotificationPreferences value, $Res Function(NotificationPreferences) _then) = _$NotificationPreferencesCopyWithImpl;
@useResult
$Res call({
 bool pushEnabled, bool emailEnabled, bool taskReminders, bool upcomingDeadlines, bool overdueTasks, bool goalMilestones, bool dailySummary, int reminderLeadTimeMinutes, String preferredDailySummaryTime, DateTime? updatedAt
});




}
/// @nodoc
class _$NotificationPreferencesCopyWithImpl<$Res>
    implements $NotificationPreferencesCopyWith<$Res> {
  _$NotificationPreferencesCopyWithImpl(this._self, this._then);

  final NotificationPreferences _self;
  final $Res Function(NotificationPreferences) _then;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pushEnabled = null,Object? emailEnabled = null,Object? taskReminders = null,Object? upcomingDeadlines = null,Object? overdueTasks = null,Object? goalMilestones = null,Object? dailySummary = null,Object? reminderLeadTimeMinutes = null,Object? preferredDailySummaryTime = null,Object? updatedAt = freezed,}) {
  return _then(NotificationPreferences(
pushEnabled: null == pushEnabled ? _self.pushEnabled : pushEnabled // ignore: cast_nullable_to_non_nullable
as bool,emailEnabled: null == emailEnabled ? _self.emailEnabled : emailEnabled // ignore: cast_nullable_to_non_nullable
as bool,taskReminders: null == taskReminders ? _self.taskReminders : taskReminders // ignore: cast_nullable_to_non_nullable
as bool,upcomingDeadlines: null == upcomingDeadlines ? _self.upcomingDeadlines : upcomingDeadlines // ignore: cast_nullable_to_non_nullable
as bool,overdueTasks: null == overdueTasks ? _self.overdueTasks : overdueTasks // ignore: cast_nullable_to_non_nullable
as bool,goalMilestones: null == goalMilestones ? _self.goalMilestones : goalMilestones // ignore: cast_nullable_to_non_nullable
as bool,dailySummary: null == dailySummary ? _self.dailySummary : dailySummary // ignore: cast_nullable_to_non_nullable
as bool,reminderLeadTimeMinutes: null == reminderLeadTimeMinutes ? _self.reminderLeadTimeMinutes : reminderLeadTimeMinutes // ignore: cast_nullable_to_non_nullable
as int,preferredDailySummaryTime: null == preferredDailySummaryTime ? _self.preferredDailySummaryTime : preferredDailySummaryTime // ignore: cast_nullable_to_non_nullable
as String,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [NotificationPreferences].
extension NotificationPreferencesPatterns on NotificationPreferences {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NotificationPreferences value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NotificationPreferences() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NotificationPreferences value)  $default,){
final _that = this;
switch (_that) {
case _NotificationPreferences():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NotificationPreferences value)?  $default,){
final _that = this;
switch (_that) {
case _NotificationPreferences() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool pushEnabled,  bool emailEnabled,  bool taskReminders,  bool upcomingDeadlines,  bool overdueTasks,  bool goalMilestones,  bool dailySummary,  int reminderLeadTimeMinutes,  String preferredDailySummaryTime,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NotificationPreferences() when $default != null:
return $default(_that.pushEnabled,_that.emailEnabled,_that.taskReminders,_that.upcomingDeadlines,_that.overdueTasks,_that.goalMilestones,_that.dailySummary,_that.reminderLeadTimeMinutes,_that.preferredDailySummaryTime,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool pushEnabled,  bool emailEnabled,  bool taskReminders,  bool upcomingDeadlines,  bool overdueTasks,  bool goalMilestones,  bool dailySummary,  int reminderLeadTimeMinutes,  String preferredDailySummaryTime,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _NotificationPreferences():
return $default(_that.pushEnabled,_that.emailEnabled,_that.taskReminders,_that.upcomingDeadlines,_that.overdueTasks,_that.goalMilestones,_that.dailySummary,_that.reminderLeadTimeMinutes,_that.preferredDailySummaryTime,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool pushEnabled,  bool emailEnabled,  bool taskReminders,  bool upcomingDeadlines,  bool overdueTasks,  bool goalMilestones,  bool dailySummary,  int reminderLeadTimeMinutes,  String preferredDailySummaryTime,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _NotificationPreferences() when $default != null:
return $default(_that.pushEnabled,_that.emailEnabled,_that.taskReminders,_that.upcomingDeadlines,_that.overdueTasks,_that.goalMilestones,_that.dailySummary,_that.reminderLeadTimeMinutes,_that.preferredDailySummaryTime,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NotificationPreferences implements NotificationPreferences {
  const _NotificationPreferences({this.pushEnabled = true, this.emailEnabled = true, this.taskReminders = true, this.upcomingDeadlines = true, this.overdueTasks = true, this.goalMilestones = true, this.dailySummary = false, this.reminderLeadTimeMinutes = 15, this.preferredDailySummaryTime = '09:00', this.updatedAt});
  factory _NotificationPreferences.fromJson(Map<String, dynamic> json) => _$NotificationPreferencesFromJson(json);

@override@JsonKey() final  bool pushEnabled;
@override@JsonKey() final  bool emailEnabled;
@override@JsonKey() final  bool taskReminders;
@override@JsonKey() final  bool upcomingDeadlines;
@override@JsonKey() final  bool overdueTasks;
@override@JsonKey() final  bool goalMilestones;
@override@JsonKey() final  bool dailySummary;
@override@JsonKey() final  int reminderLeadTimeMinutes;
@override@JsonKey() final  String preferredDailySummaryTime;
@override final  DateTime? updatedAt;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationPreferencesCopyWith<_NotificationPreferences> get copyWith => __$NotificationPreferencesCopyWithImpl<_NotificationPreferences>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NotificationPreferencesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationPreferences&&(identical(other.pushEnabled, pushEnabled) || other.pushEnabled == pushEnabled)&&(identical(other.emailEnabled, emailEnabled) || other.emailEnabled == emailEnabled)&&(identical(other.taskReminders, taskReminders) || other.taskReminders == taskReminders)&&(identical(other.upcomingDeadlines, upcomingDeadlines) || other.upcomingDeadlines == upcomingDeadlines)&&(identical(other.overdueTasks, overdueTasks) || other.overdueTasks == overdueTasks)&&(identical(other.goalMilestones, goalMilestones) || other.goalMilestones == goalMilestones)&&(identical(other.dailySummary, dailySummary) || other.dailySummary == dailySummary)&&(identical(other.reminderLeadTimeMinutes, reminderLeadTimeMinutes) || other.reminderLeadTimeMinutes == reminderLeadTimeMinutes)&&(identical(other.preferredDailySummaryTime, preferredDailySummaryTime) || other.preferredDailySummaryTime == preferredDailySummaryTime)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pushEnabled,emailEnabled,taskReminders,upcomingDeadlines,overdueTasks,goalMilestones,dailySummary,reminderLeadTimeMinutes,preferredDailySummaryTime,updatedAt);
}

@override
String toString() {
    return 'NotificationPreferences(pushEnabled: $pushEnabled, emailEnabled: $emailEnabled, taskReminders: $taskReminders, upcomingDeadlines: $upcomingDeadlines, overdueTasks: $overdueTasks, goalMilestones: $goalMilestones, dailySummary: $dailySummary, reminderLeadTimeMinutes: $reminderLeadTimeMinutes, preferredDailySummaryTime: $preferredDailySummaryTime, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$NotificationPreferencesCopyWith<$Res> implements $NotificationPreferencesCopyWith<$Res> {
  factory _$NotificationPreferencesCopyWith(_NotificationPreferences value, $Res Function(_NotificationPreferences) _then) = __$NotificationPreferencesCopyWithImpl;
@override @useResult
$Res call({
 bool pushEnabled, bool emailEnabled, bool taskReminders, bool upcomingDeadlines, bool overdueTasks, bool goalMilestones, bool dailySummary, int reminderLeadTimeMinutes, String preferredDailySummaryTime, DateTime? updatedAt
});




}
/// @nodoc
class __$NotificationPreferencesCopyWithImpl<$Res>
    implements _$NotificationPreferencesCopyWith<$Res> {
  __$NotificationPreferencesCopyWithImpl(this._self, this._then);

  final _NotificationPreferences _self;
  final $Res Function(_NotificationPreferences) _then;

/// Create a copy of NotificationPreferences
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pushEnabled = null,Object? emailEnabled = null,Object? taskReminders = null,Object? upcomingDeadlines = null,Object? overdueTasks = null,Object? goalMilestones = null,Object? dailySummary = null,Object? reminderLeadTimeMinutes = null,Object? preferredDailySummaryTime = null,Object? updatedAt = freezed,}) {
  return _then(_NotificationPreferences(
pushEnabled: null == pushEnabled ? _self.pushEnabled : pushEnabled // ignore: cast_nullable_to_non_nullable
as bool,emailEnabled: null == emailEnabled ? _self.emailEnabled : emailEnabled // ignore: cast_nullable_to_non_nullable
as bool,taskReminders: null == taskReminders ? _self.taskReminders : taskReminders // ignore: cast_nullable_to_non_nullable
as bool,upcomingDeadlines: null == upcomingDeadlines ? _self.upcomingDeadlines : upcomingDeadlines // ignore: cast_nullable_to_non_nullable
as bool,overdueTasks: null == overdueTasks ? _self.overdueTasks : overdueTasks // ignore: cast_nullable_to_non_nullable
as bool,goalMilestones: null == goalMilestones ? _self.goalMilestones : goalMilestones // ignore: cast_nullable_to_non_nullable
as bool,dailySummary: null == dailySummary ? _self.dailySummary : dailySummary // ignore: cast_nullable_to_non_nullable
as bool,reminderLeadTimeMinutes: null == reminderLeadTimeMinutes ? _self.reminderLeadTimeMinutes : reminderLeadTimeMinutes // ignore: cast_nullable_to_non_nullable
as int,preferredDailySummaryTime: null == preferredDailySummaryTime ? _self.preferredDailySummaryTime : preferredDailySummaryTime // ignore: cast_nullable_to_non_nullable
as String,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
