import 'package:memento/features/notifications/domain/repositories/device_token_repository.dart';
import 'package:memento/features/notifications/data/datasources/device_token_remote_data_source.dart';

class DeviceTokenRepositoryImpl implements DeviceTokenRepository {
  final DeviceTokenRemoteDataSource _remoteDataSource;

  DeviceTokenRepositoryImpl(this._remoteDataSource);

  @override
  Future<void> registerDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? deviceModel,
  }) async {
    return _remoteDataSource.registerDeviceToken(
      userId: userId,
      token: token,
      platform: platform,
      deviceModel: deviceModel,
    );
  }

  @override
  Future<void> unregisterDeviceToken({
    required String userId,
    required String token,
  }) async {
    return _remoteDataSource.unregisterDeviceToken(
      userId: userId,
      token: token,
    );
  }

  @override
  Future<void> clearAllUserTokens(String userId) async {
    return _remoteDataSource.clearAllUserTokens(userId);
  }
}
