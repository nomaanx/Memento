import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:memento/features/notifications/domain/entities/notification_payload.dart';
import 'package:memento/features/notifications/domain/repositories/device_token_repository.dart';
import 'package:memento/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:memento/features/notifications/data/datasources/local_notification_data_source.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized in background isolate
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('[PUSH_BACKGROUND] Received background message: id=${message.messageId}, data=${message.data}');
}

class PushNotificationService {
  final FirebaseMessaging _fcm;
  final DeviceTokenRepository tokenRepository;
  final NotificationPreferencesRepository preferencesRepository;
  final LocalNotificationDataSource localNotifications;

  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  StreamSubscription<RemoteMessage>? _messageOpenedAppSubscription;

  String? _currentUserId;
  String? _currentToken;
  bool _isInitialized = false;

  void Function(NotificationPayload payload)? onNotificationNavigate;

  PushNotificationService({
    FirebaseMessaging? fcm,
    required this.tokenRepository,
    required this.preferencesRepository,
    required this.localNotifications,
  })  : _fcm = fcm ?? FirebaseMessaging.instance;

  Future<void> initialize({
    required void Function(NotificationPayload payload) onNavigate,
  }) async {
    if (_isInitialized) return;
    onNotificationNavigate = onNavigate;

    // Set background messaging handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Initialize local notifications with tap callback
    await localNotifications.initialize(
      onNotificationTapped: (payload) {
        debugPrint('[PUSH] Local notification tapped with route: ${payload.getSafeRoute()}');
        onNotificationNavigate?.call(payload);
      },
    );

    // Foreground message handler
    _foregroundMessageSubscription?.cancel();
    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Message opened app from background handler
    _messageOpenedAppSubscription?.cancel();
    _messageOpenedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Check if app was launched from a terminated state via a notification
    try {
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('[PUSH] App opened from terminated state via message: ${initialMessage.messageId}');
        _handleMessageOpenedApp(initialMessage);
      }
    } catch (e) {
      debugPrint('[PUSH] getInitialMessage non-fatal error: $e');
    }

    _isInitialized = true;
    debugPrint('[PUSH] PushNotificationService initialized.');
  }

  /// Called when the authenticated user changes (login or session restore).
  Future<void> onUserAuthenticated(String userId) async {
    _currentUserId = userId;

    // Request permissions gracefully
    await requestPermissions();

    // Register current token
    await _registerCurrentDeviceToken();

    // Listen for FCM token refreshes
    _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _fcm.onTokenRefresh.listen((newToken) async {
      debugPrint('[PUSH] FCM token refreshed: ${newToken.substring(0, 10)}...');
      _currentToken = newToken;
      if (_currentUserId != null) {
        await tokenRepository.registerDeviceToken(
          userId: _currentUserId!,
          token: newToken,
          platform: Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web'),
          deviceModel: Platform.operatingSystemVersion,
        );
      }
    });
  }

  /// Called when user logs out. Unregisters token from Firestore to prevent stale deliveries.
  Future<void> onUserSignedOut() async {
    if (_currentUserId != null && _currentToken != null) {
      await tokenRepository.unregisterDeviceToken(
        userId: _currentUserId!,
        token: _currentToken!,
      );
    }
    _tokenRefreshSubscription?.cancel();
    _currentUserId = null;
    _currentToken = null;

    try {
      // Delete token instance so next login receives a fresh association
      await _fcm.deleteToken();
    } catch (e) {
      debugPrint('[PUSH] deleteToken non-fatal error: $e');
    }
  }

  Future<bool> requestPermissions() async {
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      final isAuthorized = settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      // Also request local notification permission on Android 13+ (API 33+)
      if (Platform.isAndroid) {
        await localNotifications.requestPermission();
      }

      debugPrint('[PUSH] FCM Authorization status: ${settings.authorizationStatus}');
      return isAuthorized;
    } catch (e) {
      debugPrint('[PUSH] Request permission error: $e');
      return false;
    }
  }

  Future<void> _registerCurrentDeviceToken() async {
    if (_currentUserId == null) return;

    try {
      final token = await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        await tokenRepository.registerDeviceToken(
          userId: _currentUserId!,
          token: token,
          platform: Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web'),
          deviceModel: Platform.operatingSystemVersion,
        );
      }
    } catch (e) {
      debugPrint('[PUSH] Failed to obtain or register FCM token: $e');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('[PUSH] Foreground message received: title=${message.notification?.title}, data=${message.data}');

    if (_currentUserId != null) {
      final prefs = await preferencesRepository.getPreferences(_currentUserId!);
      if (!prefs.pushEnabled) {
        debugPrint('[PUSH] Skipping foreground notification: Push notifications disabled in user preferences.');
        return;
      }
    }

    final title = message.notification?.title ?? message.data['title'] ?? 'Memento Update';
    final body = message.notification?.body ?? message.data['body'] ?? '';

    final payload = NotificationPayload.fromJson(message.data);

    // Show heads-up notification in foreground
    final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    await localNotifications.showNotification(
      id: notificationId,
      title: title,
      body: body,
      payload: payload,
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('[PUSH] Notification opened by user: ${message.data}');
    final payload = NotificationPayload.fromJson(message.data);
    onNotificationNavigate?.call(payload);
  }

  /// Sends a local test notification to verify foreground display and tap navigation
  Future<void> sendLocalTestNotification() async {
    final payload = NotificationPayload(
      id: 'test_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Memento Notification Active',
      body: 'Push notification services and local alert channels are operational.',
      type: NotificationType.testNotification,
      timestamp: DateTime.now(),
      data: {'source': 'diagnostic_test'},
    );

    await localNotifications.showNotification(
      id: 99999,
      title: payload.title,
      body: payload.body,
      payload: payload,
    );
  }

  void dispose() {
    _tokenRefreshSubscription?.cancel();
    _foregroundMessageSubscription?.cancel();
    _messageOpenedAppSubscription?.cancel();
  }
}
