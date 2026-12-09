import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:memento/features/notifications/domain/entities/notification_payload.dart';

abstract class LocalNotificationDataSource {
  Future<void> initialize({void Function(NotificationPayload payload)? onNotificationTapped});
  Future<bool> requestPermission();
  Future<bool> areNotificationsEnabled();
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    NotificationPayload? payload,
    String? channelId,
  });
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationPayload? payload,
    String? channelId,
  });
  Future<void> cancelNotification(int id);
  Future<void> cancelAll();
}

class LocalNotificationDataSourceImpl implements LocalNotificationDataSource {
  final FlutterLocalNotificationsPlugin _notificationsPlugin;
  bool _isInitialized = false;
  void Function(NotificationPayload payload)? _onTappedCallback;

  LocalNotificationDataSourceImpl([FlutterLocalNotificationsPlugin? plugin])
      : _notificationsPlugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String remindersChannelId = 'memento_reminders_channel';
  static const String updatesChannelId = 'memento_updates_channel';

  @override
  Future<void> initialize({void Function(NotificationPayload payload)? onNotificationTapped}) async {
    if (_isInitialized) return;
    _onTappedCallback = onNotificationTapped;

    try {
      tz.initializeTimeZones();
    } catch (e) {
      debugPrint('[NOTIFICATION] Timezone initialization error: $e');
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    try {
      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('[NOTIFICATION] Notification clicked: payload=${response.payload}');
          if (response.payload != null && response.payload!.isNotEmpty) {
            try {
              final json = jsonDecode(response.payload!) as Map<String, dynamic>;
              final payload = NotificationPayload.fromJson(json);
              _onTappedCallback?.call(payload);
            } catch (e) {
              debugPrint('[NOTIFICATION] Failed to parse response payload: $e');
            }
          }
        },
      );

      // Create Android Notification Channels
      final androidPlatform = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlatform != null) {
        await androidPlatform.createNotificationChannel(
          const AndroidNotificationChannel(
            remindersChannelId,
            'Task & Deadline Reminders',
            description: 'Time-sensitive reminders for tasks, projects, and deadlines in Memento.',
            importance: Importance.high,
            enableVibration: true,
            playSound: true,
          ),
        );

        await androidPlatform.createNotificationChannel(
          const AndroidNotificationChannel(
            updatesChannelId,
            'General Updates & Summaries',
            description: 'Daily summaries, milestones, and announcements in Memento.',
            importance: Importance.defaultImportance,
            enableVibration: false,
            playSound: true,
          ),
        );
      }

      _isInitialized = true;
      debugPrint('[NOTIFICATION] LocalNotificationDataSource initialized successfully.');
    } catch (e) {
      debugPrint('[NOTIFICATION] LocalNotificationDataSource initialization failed: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isInitialized) await initialize();

    try {
      final androidPlatform = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlatform != null) {
        final granted = await androidPlatform.requestNotificationsPermission();
        return granted ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('[NOTIFICATION] Request permission error: $e');
      return false;
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (!_isInitialized) await initialize();

    try {
      final androidPlatform = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlatform != null) {
        final enabled = await androidPlatform.areNotificationsEnabled();
        return enabled ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('[NOTIFICATION] Check enabled status error: $e');
      return false;
    }
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    NotificationPayload? payload,
    String? channelId,
  }) async {
    if (!_isInitialized) await initialize();

    final targetChannel = channelId ?? remindersChannelId;

    final androidDetails = AndroidNotificationDetails(
      targetChannel,
      targetChannel == remindersChannelId ? 'Task & Deadline Reminders' : 'General Updates & Summaries',
      channelDescription: 'Memento notifications',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );

    final payloadStr = payload != null ? jsonEncode(payload.toJson()) : null;

    try {
      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: platformDetails,
        payload: payloadStr,
      );
    } catch (e) {
      debugPrint('[NOTIFICATION] Show notification error: $e');
    }
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationPayload? payload,
    String? channelId,
  }) async {
    if (!_isInitialized) await initialize();

    final now = DateTime.now();
    if (scheduledDate.isBefore(now)) {
      debugPrint('[NOTIFICATION] Skipping past schedule: $scheduledDate (current time: $now)');
      return;
    }

    final targetChannel = channelId ?? remindersChannelId;

    final androidDetails = AndroidNotificationDetails(
      targetChannel,
      'Task & Deadline Reminders',
      channelDescription: 'Scheduled reminders for Memento tasks and goals.',
      importance: Importance.high,
      priority: Priority.high,
    );

    final platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );

    final payloadStr = payload != null ? jsonEncode(payload.toJson()) : null;
    final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);

    try {
      await _notificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: platformDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payloadStr,
      );
      debugPrint('[NOTIFICATION] Scheduled notification id=$id for $tzDate');
    } catch (e) {
      debugPrint('[NOTIFICATION] Scheduled notification error: $e');
    }
  }

  @override
  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) await initialize();
    try {
      await _notificationsPlugin.cancel(id: id);
      debugPrint('[NOTIFICATION] Cancelled notification id=$id');
    } catch (e) {
      debugPrint('[NOTIFICATION] Cancel notification error: $e');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_isInitialized) await initialize();
    try {
      await _notificationsPlugin.cancelAll();
      debugPrint('[NOTIFICATION] Cancelled all local notifications');
    } catch (e) {
      debugPrint('[NOTIFICATION] Cancel all error: $e');
    }
  }
}
