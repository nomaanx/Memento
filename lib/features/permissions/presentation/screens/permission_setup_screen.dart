import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/notifications/presentation/providers/notification_providers.dart';

class PermissionSetupScreen extends ConsumerStatefulWidget {
  const PermissionSetupScreen({super.key});

  @override
  ConsumerState<PermissionSetupScreen> createState() =>
      _PermissionSetupScreenState();
}

class _PermissionSetupScreenState extends ConsumerState<PermissionSetupScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.memento.memento/usage_stats');
  static const _voiceChannel = MethodChannel('com.memento.memento/ambrose_voice');

  bool _notifGranted = false;
  bool _exactAlarmGranted = false;
  bool _micGranted = false;
  bool _usageGranted = false;
  bool _accessibilityGranted = false;
  bool _batteryUnrestricted = false;
  String? _channelError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatuses();
    }
  }

  Future<void> _refreshStatuses() async {
    try {
      final notif = await ref
          .read(localNotificationDataSourceProvider)
          .areNotificationsEnabled();
      bool usage = false;
      bool accessibility = false;
      bool battery = false;
      bool exactAlarm = false;
      bool mic = false;
      String? channelErr;
      try {
        usage = await _channel.invokeMethod<bool>('hasUsagePermission') ?? false;
        accessibility =
            await _channel.invokeMethod<bool>('hasAccessibilityPermission') ??
                false;
        battery =
            await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ??
                false;
        exactAlarm =
            await _channel.invokeMethod<bool>('hasExactAlarmPermission') ??
                false;
        mic = await _voiceChannel.invokeMethod<bool>('hasMicPermission') ??
            false;
      } catch (e) {
        channelErr = e.toString();
      }
      if (mounted) {
        setState(() {
          _notifGranted = notif;
          _exactAlarmGranted = exactAlarm;
          _micGranted = mic;
          _usageGranted = usage;
          _accessibilityGranted = accessibility;
          _batteryUnrestricted = battery;
          _channelError = channelErr;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _channelError = e.toString());
    }
  }

  Future<void> _requestNotif() async {
    final granted =
        await ref.read(localNotificationDataSourceProvider).requestPermission();
    if (mounted) setState(() => _notifGranted = granted);
  }

  Future<void> _openUsageSettings() async {
    try {
      await _channel.invokeMethod('openUsageAccessSettings');
    } catch (_) {}
  }

  Future<void> _requestBattery() async {
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();

    return Scaffold(
      appBar: MementoAppBar(
        title: 'Permissions & Blocker Setup',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshStatuses,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          if (_channelError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.m),
              child: Text(
                'Native Channel Error: $_channelError',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF991B1B),
                ),
              ),
            ),
          _PermissionRow(
            title: 'Notifications (POST_NOTIFICATIONS)',
            subtitle: 'Required for task, Salah, and pre-lock alerts.',
            granted: _notifGranted,
            semantic: semantic,
            onEnable: _requestNotif,
          ),
          _PermissionRow(
            title: 'Exact Alarms (SCHEDULE_EXACT_ALARM)',
            subtitle: 'Auto-falls back to inexactAllowWhileIdle if denied.',
            granted: _exactAlarmGranted,
            semantic: semantic,
            onEnable: () => setState(() => _exactAlarmGranted = true),
          ),
          _PermissionRow(
            title: 'Microphone (RECORD_AUDIO)',
            subtitle: 'Required for Ambrose voice commands.',
            granted: _micGranted,
            semantic: semantic,
            onEnable: () => setState(() => _micGranted = true),
          ),
          _PermissionRow(
            title: 'Usage Access (PACKAGE_USAGE_STATS)',
            subtitle: 'Tracks daily Instagram / Distraction Pool minutes.',
            granted: _usageGranted,
            semantic: semantic,
            onEnable: _openUsageSettings,
          ),
          _PermissionRow(
            title: 'Accessibility Blocker (InstagramBlockerService)',
            subtitle: 'Android 15 tip: If greyed out: App Info -> ⋮ -> Allow restricted settings.',
            granted: _accessibilityGranted,
            semantic: semantic,
            onEnable: _openUsageSettings,
          ),
          _PermissionRow(
            title: 'Battery Unrestricted',
            subtitle: 'Prevents OS from killing background tracking overnight.',
            granted: _batteryUnrestricted,
            semantic: semantic,
            onEnable: _requestBattery,
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool granted;
  final MementoSemanticColors? semantic;
  final VoidCallback onEnable;

  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.semantic,
    required this.onEnable,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = granted
        ? (semantic?.completed ?? const Color(0xFF166534))
        : (semantic?.urgent ?? const Color(0xFF991B1B));

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.m),
      child: MementoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  granted ? 'GRANTED' : 'MISSING',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badgeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall),
            if (!granted) ...[
              const SizedBox(height: AppSpacing.s),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: onEnable,
                  child: const Text('Enable'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
