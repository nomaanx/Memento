enum NotificationType {
  taskReminder,
  upcomingDeadline,
  overdueTask,
  goalMilestone,
  dailySummary,
  testNotification,
  systemAnnouncement,
}

class NotificationPayload {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final String? targetId;
  final String? route;
  final DateTime timestamp;
  final Map<String, dynamic> data;

  const NotificationPayload({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.targetId,
    this.route,
    required this.timestamp,
    this.data = const {},
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'type': type.name,
        'targetId': targetId,
        'route': route,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'data': data,
      };

  static const List<String> _allowedRoutePrefixes = [
    '/home',
    '/tasks',
    '/projects',
    '/goals',
    '/calendar',
    '/notes',
    '/focus',
    '/analytics',
    '/profile',
    '/settings',
  ];

  factory NotificationPayload.fromJson(Map<String, dynamic> json) {
    NotificationType parseType(dynamic typeRaw) {
      if (typeRaw is String) {
        for (final val in NotificationType.values) {
          if (val.name == typeRaw) return val;
        }
      }
      return NotificationType.testNotification;
    }

    DateTime parseTimestamp(dynamic raw) {
      if (raw is int) {
        return DateTime.fromMillisecondsSinceEpoch(raw);
      } else if (raw is String) {
        final parsedInt = int.tryParse(raw);
        if (parsedInt != null) {
          return DateTime.fromMillisecondsSinceEpoch(parsedInt);
        }
        final parsedDate = DateTime.tryParse(raw);
        if (parsedDate != null) {
          return parsedDate;
        }
      }
      return DateTime.now();
    }

    return NotificationPayload(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Memento Notification',
      body: json['body'] as String? ?? '',
      type: parseType(json['type']),
      targetId: json['targetId'] as String?,
      route: json['route'] as String?,
      timestamp: parseTimestamp(json['timestamp']),
      data: json['data'] is Map
          ? Map<String, dynamic>.from(json['data'] as Map)
          : {},
    );
  }

  /// Determines the safe deep-link route within Memento.
  String getSafeRoute() {
    if (route != null && route!.isNotEmpty && route!.startsWith('/')) {
      final isValidPrefix = _allowedRoutePrefixes.any(
        (prefix) => route == prefix || route!.startsWith('$prefix/'),
      );
      if (isValidPrefix) return route!;
    }
    switch (type) {
      case NotificationType.taskReminder:
      case NotificationType.upcomingDeadline:
      case NotificationType.overdueTask:
        return '/tasks';
      case NotificationType.goalMilestone:
        return '/goals';
      case NotificationType.dailySummary:
        return '/home';
      case NotificationType.testNotification:
      case NotificationType.systemAnnouncement:
        return '/settings/notifications';
    }
  }
}
