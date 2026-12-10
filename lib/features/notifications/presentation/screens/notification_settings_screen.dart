import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_button.dart';
import 'package:memento/features/auth/presentation/providers/auth_provider.dart';
import 'package:memento/features/notifications/domain/services/email_template_service.dart';
import 'package:memento/features/notifications/presentation/providers/notification_providers.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _isTestingPush = false;
  bool _isTestingEmail = false;

  Future<void> _handleTestPush() async {
    setState(() => _isTestingPush = true);
    try {
      final pushService = ref.read(pushNotificationServiceProvider);
      await pushService.sendLocalTestNotification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification dispatched to system tray.'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Test push notification error: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isTestingPush = false);
    }
  }

  Future<void> _handleTestEmail() async {
    setState(() => _isTestingEmail = true);
    try {
      final user = ref.read(authRepositoryProvider).currentUser;
      if (user == null || user.email == null || user.email!.isEmpty) {
        throw Exception('No verified email associated with current session.');
      }

      final emailQueueRepo = ref.read(emailQueueRepositoryProvider);
      final request = EmailTemplateService.createDiagnosticTestEmail(
        to: user.email!,
        userName: user.displayName ?? 'Memento User',
      );

      await emailQueueRepo.enqueueEmail(
        userId: user.uid,
        request: request,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Test email queued in Firestore for ${user.email}.'),
          backgroundColor: const Color(0xFF10B981),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to queue test email: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isTestingEmail = false);
    }
  }

  Future<void> _requestSystemPermission() async {
    final pushService = ref.read(pushNotificationServiceProvider);
    final granted = await pushService.requestPermissions();
    ref.invalidate(notificationPermissionStatusProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Notification permission granted.'
              : 'Permission was denied. Please enable in Android Settings.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefsAsync = ref.watch(notificationPreferencesProvider);
    final permissionAsync = ref.watch(notificationPermissionStatusProvider);
    final currentUser = ref.watch(authRepositoryProvider).currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Preferences'),
      ),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading preferences: $err')),
        data: (prefs) {
          final isPermissionGranted = permissionAsync.value ?? true;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // System Permission Banner if disabled
                if (!isPermissionGranted) ...[
                  MementoCard(
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFFFBBF24), size: 28),
                        const SizedBox(width: AppSpacing.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'System Notifications Disabled',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Android notification permission is required to receive reminders.',
                                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _requestSystemPermission,
                          child: const Text('Enable'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                ],

                // Channels Section
                _buildSectionHeader(theme, 'DELIVERY CHANNELS'),
                const SizedBox(height: AppSpacing.s),
                MementoCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.notifications_active_outlined, color: theme.colorScheme.primary),
                        ),
                        title: const Text('Push Notifications', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Device alerts, sound, and heads-up banner notifications', style: TextStyle(fontSize: 12)),
                        value: prefs.pushEnabled,
                        onChanged: (val) {
                          ref.read(notificationPreferencesProvider.notifier).togglePush(val);
                        },
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.mail_outline_rounded, color: theme.colorScheme.primary),
                        ),
                        title: const Text('Email Notifications', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          currentUser?.email != null ? 'Delivered to ${currentUser!.email}' : 'Delivered to your registered email',
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: prefs.emailEnabled,
                        onChanged: (val) {
                          ref.read(notificationPreferencesProvider.notifier).toggleEmail(val);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Category Preferences
                _buildSectionHeader(theme, 'NOTIFICATION CATEGORIES'),
                const SizedBox(height: AppSpacing.s),
                MementoCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Task Reminders', style: TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: const Text('Alerts for specific tasks with set due dates', style: TextStyle(fontSize: 12)),
                        value: prefs.taskReminders,
                        onChanged: prefs.pushEnabled || prefs.emailEnabled
                            ? (val) => ref.read(notificationPreferencesProvider.notifier).toggleCategory(taskReminders: val)
                            : null,
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Upcoming Deadlines', style: TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: const Text('Advance notice when project or goal deadlines approach', style: TextStyle(fontSize: 12)),
                        value: prefs.upcomingDeadlines,
                        onChanged: prefs.pushEnabled || prefs.emailEnabled
                            ? (val) => ref.read(notificationPreferencesProvider.notifier).toggleCategory(upcomingDeadlines: val)
                            : null,
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Overdue Task Alerts', style: TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: const Text('Notifications when tasks slip past their scheduled due time', style: TextStyle(fontSize: 12)),
                        value: prefs.overdueTasks,
                        onChanged: prefs.pushEnabled || prefs.emailEnabled
                            ? (val) => ref.read(notificationPreferencesProvider.notifier).toggleCategory(overdueTasks: val)
                            : null,
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Goal & Milestone Progress', style: TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: const Text('Celebrations and updates when milestones are achieved', style: TextStyle(fontSize: 12)),
                        value: prefs.goalMilestones,
                        onChanged: prefs.pushEnabled || prefs.emailEnabled
                            ? (val) => ref.read(notificationPreferencesProvider.notifier).toggleCategory(goalMilestones: val)
                            : null,
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Daily Summary', style: TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(
                          prefs.dailySummary
                              ? 'Scheduled daily at ${prefs.preferredDailySummaryTime}'
                              : 'Morning overview of scheduled tasks and priority focus',
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: prefs.dailySummary,
                        onChanged: prefs.pushEnabled || prefs.emailEnabled
                            ? (val) => ref.read(notificationPreferencesProvider.notifier).toggleCategory(dailySummary: val)
                            : null,
                      ),
                      if (prefs.dailySummary) ...[
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Summary Delivery Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          subtitle: const Text('Tap to change preferred briefing time', style: TextStyle(fontSize: 12)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              prefs.preferredDailySummaryTime,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          onTap: () async {
                            final parts = prefs.preferredDailySummaryTime.split(':');
                            final initialHour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 9) : 9;
                            final initialMinute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
                            );
                            if (picked != null) {
                              final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                              ref.read(notificationPreferencesProvider.notifier).setDailySummaryTime(formatted);
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Timing Section
                _buildSectionHeader(theme, 'REMINDER TIMING'),
                const SizedBox(height: AppSpacing.s),
                MementoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Advance Lead Time',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'How far in advance of a task due time to deliver your reminder',
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildLeadTimeChip(0, 'At due time', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(5, '5m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(10, '10m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(15, '15m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(25, '25m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(30, '30m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(60, '60m', prefs.reminderLeadTimeMinutes),
                          _buildLeadTimeChip(1440, '1 day', prefs.reminderLeadTimeMinutes),
                          ActionChip(
                            label: Text(
                              ![0, 5, 10, 15, 25, 30, 60, 1440].contains(prefs.reminderLeadTimeMinutes)
                                  ? 'Custom (${prefs.reminderLeadTimeMinutes}m)'
                                  : 'Custom...',
                            ),
                            onPressed: () => _showCustomLeadTimeDialog(prefs.reminderLeadTimeMinutes),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Verification & Diagnostics Card
                _buildSectionHeader(theme, 'DIAGNOSTICS & VERIFICATION'),
                const SizedBox(height: AppSpacing.s),
                MementoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verify Notification Pipeline',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Dispatch a diagnostic alert to verify local notification channels and test email queue insertion.',
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                      const SizedBox(height: AppSpacing.l),
                      Row(
                        children: [
                          Expanded(
                            child: MementoButton(
                              label: 'Test Push',
                              icon: Icons.notifications_none_rounded,
                              isLoading: _isTestingPush,
                              onPressed: _handleTestPush,
                              type: ButtonType.secondary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.m),
                          Expanded(
                            child: MementoButton(
                              label: 'Test Email',
                              icon: Icons.send_outlined,
                              isLoading: _isTestingEmail,
                              onPressed: _handleTestEmail,
                              type: ButtonType.secondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Future<void> _showCustomLeadTimeDialog(int currentMinutes) async {
    final controller = TextEditingController(
      text: currentMinutes > 0 ? currentMinutes.toString() : '15',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Custom Reminder Lead Time'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutes before due time (1–1440)',
            hintText: 'e.g. 25',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 1 && parsed <= 1440) {
                Navigator.of(dialogContext).pop(parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      await ref.read(notificationPreferencesProvider.notifier).setReminderLeadTime(result);
    }
  }

  Widget _buildLeadTimeChip(int minutes, String label, int currentSelected) {
    final isSelected = minutes == currentSelected;
    final theme = Theme.of(context);

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          ref.read(notificationPreferencesProvider.notifier).setLeadTime(minutes);
        }
      },
      selectedColor: theme.colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
