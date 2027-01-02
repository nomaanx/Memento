import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';

class InstagramBlockerScreen extends StatefulWidget {
  const InstagramBlockerScreen({super.key});

  @override
  State<InstagramBlockerScreen> createState() => _InstagramBlockerScreenState();
}

class _InstagramBlockerScreenState extends State<InstagramBlockerScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.memento.memento/usage_stats');

  int _baseLimit = 45;
  int _usedMinutes = 0;
  bool _usageGranted = false;
  bool _accessibilityGranted = false;
  String _lastEvent = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    try {
      final usageGranted =
          await _channel.invokeMethod<bool>('hasUsagePermission') ?? false;
      final accGranted =
          await _channel.invokeMethod<bool>('hasAccessibilityPermission') ??
              false;
      final limits =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getAppLimits');
      final usage = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getTodayUsageMinutes',
        {'packageNames': ['com.instagram.android']},
      );
      final diag =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getDiagnostics');

      if (!mounted) return;
      setState(() {
        _usageGranted = usageGranted;
        _accessibilityGranted = accGranted;
        _baseLimit =
            (limits?['com.instagram.android'] as num?)?.toInt() ?? 45;
        _usedMinutes =
            (usage?['com.instagram.android'] as num?)?.toInt() ?? 0;
        _lastEvent = diag?['lastBlockerEvent']?.toString() ?? '';
      });
    } catch (_) {}
  }

  Future<void> _setLimit(int minutes) async {
    try {
      await _channel.invokeMethod('setAppLimit', {
        'packageName': 'com.instagram.android',
        'limitMinutes': minutes,
      });
      await _refresh();
    } catch (_) {}
  }

  Future<void> _unlockTemp(int minutes) async {
    try {
      await _channel.invokeMethod('grantTemporaryUnlock', {
        'packageName': 'com.instagram.android',
        'minutes': minutes,
      });
      await _refresh();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (_baseLimit - _usedMinutes).clamp(0, _baseLimit);
    final pct = _baseLimit <= 0 ? 0.0 : (_usedMinutes / _baseLimit).clamp(0.0, 1.0);

    return Scaffold(
      appBar: MementoAppBar(
        title: 'Instagram Blocker',
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Usage Today: $_usedMinutes / $_baseLimit min',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.s),
                LinearProgressIndicator(value: pct),
                const SizedBox(height: AppSpacing.s),
                Text('Remaining Allowance: $remaining min'),
                if (_lastEvent.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text('Last Event: $_lastEvent',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily Limit',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.s),
                Wrap(
                  spacing: AppSpacing.s,
                  children: [2, 15, 30, 45, 60]
                      .map((m) => ChoiceChip(
                            label: Text('${m}m'),
                            selected: _baseLimit == m,
                            onSelected: (_) => _setLimit(m),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Native Enforcement Status',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.s),
                Text('Usage Access: ${_usageGranted ? "Granted" : "Not Granted"}'),
                Text(
                    'Accessibility Service: ${_accessibilityGranted ? "Enabled" : "Disabled"}'),
                const SizedBox(height: AppSpacing.s),
                Wrap(
                  spacing: AppSpacing.s,
                  children: [
                    OutlinedButton(
                      onPressed: () => _unlockTemp(5),
                      child: const Text('Unlock 5m'),
                    ),
                    OutlinedButton(
                      onPressed: () => _unlockTemp(10),
                      child: const Text('Unlock 10m'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
