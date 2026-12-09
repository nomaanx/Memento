abstract class DeviceTokenRepository {
  Future<void> registerDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? deviceModel,
  });

  Future<void> unregisterDeviceToken({
    required String userId,
    required String token,
  });

  Future<void> clearAllUserTokens(String userId);
}
