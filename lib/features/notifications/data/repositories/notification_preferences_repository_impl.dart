import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_local_data_source.dart';
import 'package:memento/features/notifications/data/datasources/notification_preferences_remote_data_source.dart';

class NotificationPreferencesRepositoryImpl implements NotificationPreferencesRepository {
  final NotificationPreferencesLocalDataSource _localDataSource;
  final NotificationPreferencesRemoteDataSource _remoteDataSource;

  NotificationPreferencesRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
  );

  @override
  Future<NotificationPreferences> getPreferences(String userId) async {
    final local = await _localDataSource.getPreferences(userId);
    if (local != null) {
      return local;
    }

    // Initialize local defaults first so subsequent calls never hang or fail
    const defaultPrefs = NotificationPreferences();
    await _localDataSource.savePreferences(userId, defaultPrefs);

    try {
      final remote = await _remoteDataSource.getPreferences(userId);
      if (remote != null) {
        await _localDataSource.savePreferences(userId, remote);
        return remote;
      }
    } catch (_) {}

    return defaultPrefs;
  }

  @override
  Future<void> savePreferences(String userId, NotificationPreferences preferences) async {
    await _localDataSource.savePreferences(userId, preferences);
    try {
      await _remoteDataSource.savePreferences(userId, preferences);
    } catch (_) {}
  }

  @override
  Stream<NotificationPreferences> watchPreferences(String userId) {
    return _remoteDataSource.watchPreferences(userId).map((remote) {
      if (remote != null) {
        _localDataSource.savePreferences(userId, remote);
        return remote;
      }
      return const NotificationPreferences();
    }).handleError((_) {
      return const NotificationPreferences();
    });
  }
}
