import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';

abstract class NotificationPreferencesRepository {
  Future<NotificationPreferences> getPreferences(String userId);
  Future<void> savePreferences(String userId, NotificationPreferences preferences);
  Stream<NotificationPreferences> watchPreferences(String userId);
}
