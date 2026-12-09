import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';

abstract class NotificationPreferencesLocalDataSource {
  Future<NotificationPreferences?> getPreferences(String userId);
  Future<void> savePreferences(String userId, NotificationPreferences preferences);
  Future<void> clearPreferences(String userId);
}

class NotificationPreferencesLocalDataSourceImpl implements NotificationPreferencesLocalDataSource {
  final SharedPreferences _prefs;

  NotificationPreferencesLocalDataSourceImpl(this._prefs);

  String _getKey(String userId) => 'memento_notification_preferences_$userId';

  @override
  Future<NotificationPreferences?> getPreferences(String userId) async {
    final raw = _prefs.getString(_getKey(userId));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return NotificationPreferences.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> savePreferences(String userId, NotificationPreferences preferences) async {
    final json = preferences.toJson();
    await _prefs.setString(_getKey(userId), jsonEncode(json));
  }

  @override
  Future<void> clearPreferences(String userId) async {
    await _prefs.remove(_getKey(userId));
  }
}
