import 'package:memento/features/notifications/domain/entities/email_delivery_request.dart';

class EmailTemplateService {
  static const String _brandMidnight = '#0B1020';
  static const String _brandCard = '#151D32';
  static const String _brandAccent = '#3B82F6';
  static const String _brandTextPrimary = '#F8FAFC';
  static const String _brandTextSecondary = '#94A3B8';

  static String _wrapHtml({
    required String title,
    required String contentHtml,
    required String actionButtonText,
    required String actionUrl,
  }) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$title</title>
  <style>
    body { margin: 0; padding: 0; background-color: #050811; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: $_brandTextPrimary; }
    .container { max-width: 580px; margin: 30px auto; background: $_brandMidnight; border-radius: 16px; overflow: hidden; border: 1px solid #1E293B; box-shadow: 0 10px 25px rgba(0,0,0,0.5); }
    .header { padding: 32px 32px 20px 32px; text-align: center; border-bottom: 1px solid #1E293B; }
    .logo-text { font-size: 22px; font-weight: 800; letter-spacing: 3px; color: $_brandTextPrimary; margin: 0; }
    .logo-sub { font-size: 11px; letter-spacing: 1px; color: $_brandAccent; text-transform: uppercase; margin-top: 4px; }
    .content { padding: 32px; }
    .title { font-size: 20px; font-weight: 700; color: $_brandTextPrimary; margin: 0 0 16px 0; }
    .card { background: $_brandCard; border-radius: 12px; padding: 20px; border: 1px solid #1E293B; margin: 20px 0; }
    .btn-container { text-align: center; margin: 30px 0 10px 0; }
    .btn { background: $_brandAccent; color: #FFFFFF !important; text-decoration: none; padding: 14px 28px; border-radius: 8px; font-weight: 600; display: inline-block; font-size: 15px; }
    .footer { padding: 24px 32px; text-align: center; font-size: 12px; color: $_brandTextSecondary; border-top: 1px solid #1E293B; background: #070B16; }
    .footer a { color: $_brandAccent; text-decoration: none; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <div class="logo-text">MEMENTO</div>
      <div class="logo-sub">Digital Second Brain</div>
    </div>
    <div class="content">
      <h2 class="title">$title</h2>
      $contentHtml
      <div class="btn-container">
        <a href="$actionUrl" class="btn">$actionButtonText</a>
      </div>
    </div>
    <div class="footer">
      <p>This message was sent to your registered Memento account.</p>
      <p>To manage your push and email alerts, adjust your <a href="https://memento.app/settings/notifications">Notification Preferences</a> in Memento.</p>
      <p>&copy; 2026 Memento Productivity System</p>
    </div>
  </div>
</body>
</html>
''';
  }

  static EmailDeliveryRequest createTaskReminderEmail({
    required String to,
    required String taskTitle,
    required String? taskDescription,
    required DateTime dueDate,
    required String taskId,
  }) {
    final dateStr = '${dueDate.day}/${dueDate.month}/${dueDate.year} at ${dueDate.hour.toString().padLeft(2, '0')}:${dueDate.minute.toString().padLeft(2, '0')}';
    final htmlContent = '''
      <p style="color: $_brandTextSecondary; font-size: 15px; line-height: 1.5;">You have an upcoming task reminder scheduled in Memento:</p>
      <div class="card">
        <div style="font-size: 18px; font-weight: bold; color: $_brandTextPrimary; margin-bottom: 8px;">$taskTitle</div>
        ${taskDescription != null && taskDescription.isNotEmpty ? '<div style="color: $_brandTextSecondary; font-size: 14px; margin-bottom: 12px;">$taskDescription</div>' : ''}
        <div style="color: #FBBF24; font-size: 13px; font-weight: 600;">&#128337; Due: $dateStr</div>
      </div>
    ''';

    final textContent = '''
MEMENTO TASK REMINDER
---------------------
Task: $taskTitle
${taskDescription != null && taskDescription.isNotEmpty ? 'Description: $taskDescription\n' : ''}Due: $dateStr

Open Memento to view or complete this task.
''';

    return EmailDeliveryRequest(
      id: 'task_${taskId}_${DateTime.now().millisecondsSinceEpoch}',
      to: to,
      subject: 'Memento Reminder: $taskTitle',
      textBody: textContent,
      htmlBody: _wrapHtml(
        title: 'Task Reminder',
        contentHtml: htmlContent,
        actionButtonText: 'View Task in Memento',
        actionUrl: 'https://memento.app/tasks',
      ),
      templateName: 'task_reminder',
      createdAt: DateTime.now(),
      metadata: {'taskId': taskId, 'type': 'task_reminder'},
    );
  }

  static EmailDeliveryRequest createOverdueTaskEmail({
    required String to,
    required String taskTitle,
    required DateTime dueDate,
    required String taskId,
  }) {
    final dateStr = '${dueDate.day}/${dueDate.month}/${dueDate.year}';
    final htmlContent = '''
      <p style="color: $_brandTextSecondary; font-size: 15px; line-height: 1.5;">A task in your workspace has passed its scheduled deadline:</p>
      <div class="card" style="border-left: 4px solid #EF4444;">
        <div style="font-size: 18px; font-weight: bold; color: $_brandTextPrimary; margin-bottom: 8px;">$taskTitle</div>
        <div style="color: #EF4444; font-size: 13px; font-weight: 600;">Overdue since: $dateStr</div>
      </div>
      <p style="color: $_brandTextSecondary; font-size: 14px;">Review and reschedule or mark this task complete to keep your productivity streak alive.</p>
    ''';

    final textContent = '''
MEMENTO OVERDUE TASK ALERT
--------------------------
Task: $taskTitle
Overdue since: $dateStr

Open Memento to reschedule or complete this task.
''';

    return EmailDeliveryRequest(
      id: 'overdue_${taskId}_${DateTime.now().millisecondsSinceEpoch}',
      to: to,
      subject: 'Overdue Task: $taskTitle',
      textBody: textContent,
      htmlBody: _wrapHtml(
        title: 'Overdue Task Alert',
        contentHtml: htmlContent,
        actionButtonText: 'Review Overdue Task',
        actionUrl: 'https://memento.app/tasks',
      ),
      templateName: 'overdue_task',
      createdAt: DateTime.now(),
      metadata: {'taskId': taskId, 'type': 'overdue_task'},
    );
  }

  static EmailDeliveryRequest createGoalMilestoneEmail({
    required String to,
    required String goalTitle,
    required double progressPercent,
    required String goalId,
  }) {
    final htmlContent = '''
      <p style="color: $_brandTextSecondary; font-size: 15px; line-height: 1.5;">Congratulations! You achieved a key milestone towards your goal:</p>
      <div class="card" style="border-left: 4px solid #10B981;">
        <div style="font-size: 18px; font-weight: bold; color: $_brandTextPrimary; margin-bottom: 8px;">$goalTitle</div>
        <div style="color: #10B981; font-size: 14px; font-weight: 700;">Progress: ${(progressPercent * 100).toInt()}% Complete</div>
      </div>
    ''';

    final textContent = '''
MEMENTO GOAL MILESTONE
----------------------
Goal: $goalTitle
Progress: ${(progressPercent * 100).toInt()}%

Keep up the great momentum!
''';

    return EmailDeliveryRequest(
      id: 'goal_${goalId}_${DateTime.now().millisecondsSinceEpoch}',
      to: to,
      subject: 'Goal Milestone: $goalTitle',
      textBody: textContent,
      htmlBody: _wrapHtml(
        title: 'Milestone Reached! 🎉',
        contentHtml: htmlContent,
        actionButtonText: 'View Goal Progress',
        actionUrl: 'https://memento.app/goals',
      ),
      templateName: 'goal_milestone',
      createdAt: DateTime.now(),
      metadata: {'goalId': goalId, 'type': 'goal_milestone'},
    );
  }

  static EmailDeliveryRequest createDiagnosticTestEmail({
    required String to,
    required String userName,
  }) {
    final now = DateTime.now();
    final htmlContent = '''
      <p style="color: $_brandTextSecondary; font-size: 15px; line-height: 1.5;">Hello $userName,</p>
      <p style="color: $_brandTextSecondary; font-size: 15px; line-height: 1.5;">This is a diagnostic notification sent to verify that the Memento email delivery queue and template rendering engine are functioning correctly.</p>
      <div class="card">
        <div style="font-size: 14px; color: $_brandTextSecondary; margin-bottom: 6px;">Delivery Check: <span style="color: #10B981; font-weight: bold;">ONLINE</span></div>
        <div style="font-size: 14px; color: $_brandTextSecondary;">Timestamp: ${now.toIso8601String()}</div>
      </div>
    ''';

    final textContent = '''
MEMENTO TEST NOTIFICATION
-------------------------
Hello $userName,
This is a diagnostic test verifying Memento email delivery services.
Timestamp: ${now.toIso8601String()}
''';

    return EmailDeliveryRequest(
      id: 'test_${now.millisecondsSinceEpoch}',
      to: to,
      subject: 'Memento Email Delivery Verification',
      textBody: textContent,
      htmlBody: _wrapHtml(
        title: 'Diagnostic Test Email',
        contentHtml: htmlContent,
        actionButtonText: 'Return to Memento',
        actionUrl: 'https://memento.app/settings/notifications',
      ),
      templateName: 'diagnostic_test',
      createdAt: now,
      metadata: {'type': 'diagnostic_test'},
    );
  }
}
