import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/discipline/routine_engine.dart';

class PenaltiesScreen extends StatefulWidget {
  const PenaltiesScreen({super.key});

  @override
  State<PenaltiesScreen> createState() => _PenaltiesScreenState();
}

class _PenaltiesScreenState extends State<PenaltiesScreen>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('com.memento.memento/usage_stats');
  late final TabController _tabController;

  int _baseLimit = 45;
  int _highPenalty = 10;
  int _mediumPenalty = 5;
  int _lowPenalty = 3;
  int _optionalPenalty = 2;
  int _maxDailyPenalty = 45;
  bool _penaltiesEnabled = true;

  final List<PenaltyDeduction> _history = [];
  final Set<String> _reversedIds = {};
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadBaseLimit();
  }

  Future<void> _loadBaseLimit() async {
    try {
      final limits =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getAppLimits');
      final ig = (limits?['com.instagram.android'] as num?)?.toInt();
      if (ig != null && mounted) {
        setState(() => _baseLimit = ig);
      }
    } catch (_) {}
  }

  int get _activePenaltyMinutes {
    if (!_penaltiesEnabled) return 0;
    final active = _history.where((p) => !_reversedIds.contains(p.taskId)).toList();
    return _baseLimit -
        RoutineEngine.calculateEffectiveInstagramAllowance(
          baseLimitMinutes: _baseLimit,
          penalties: active,
          maxDailyPenaltyMinutes: _maxDailyPenalty,
        );
  }

  int get _effectiveLimit => (_baseLimit - _activePenaltyMinutes).clamp(0, _baseLimit);

  void _reversePenalty(PenaltyDeduction item) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reverse Penalty'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Mandatory audit reason',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) return;
              setState(() => _reversedIds.add(item.taskId));
              Navigator.pop(ctx);
            },
            child: const Text('Confirm Reversal'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const MementoAppBar(title: 'Penalties'),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Dashboard'),
              Tab(text: 'History'),
              Tab(text: 'Rules'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
          // A. Penalty Dashboard
          ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              MementoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Effective Instagram Allowance',
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.s),
                    Text('$_effectiveLimit min',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      'Base Limit: $_baseLimit min  −  Active Deductions: $_activePenaltyMinutes min = $_effectiveLimit min',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.m),
              MementoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today\'s Summary', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.s),
                    Text('Active penalties: ${_history.length - _reversedIds.length}'),
                    Text('Minutes deducted: $_activePenaltyMinutes min'),
                    Text('Enforcement: ${_penaltiesEnabled ? "Active" : "Paused"}'),
                  ],
                ),
              ),
            ],
          ),
          // B. Penalty History
          ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              Wrap(
                spacing: AppSpacing.s,
                children: ['All', 'Active', 'Reversed']
                    .map(
                      (f) => ChoiceChip(
                        label: Text(f),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.m),
              if (_history.isEmpty)
                const MementoCard(
                  child: Text('No penalty deductions recorded today.'),
                )
              else
                ..._history.where((p) {
                  final isRev = _reversedIds.contains(p.taskId);
                  if (_filter == 'Active') return !isRev;
                  if (_filter == 'Reversed') return isRev;
                  return true;
                }).map((p) {
                  final isRev = _reversedIds.contains(p.taskId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s),
                    child: MementoCard(
                      child: ListTile(
                        title: Text(p.taskTitle),
                        subtitle: Text(
                            '-${p.minutes}m • ${isRev ? "Reversed" : "Active"}'),
                        trailing: isRev
                            ? null
                            : TextButton(
                                onPressed: () => _reversePenalty(p),
                                child: const Text('Reverse'),
                              ),
                      ),
                    ),
                  );
                }),
            ],
          ),
          // C. Penalty Rules
          ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              SwitchListTile(
                title: const Text('Enable Penalties Globally'),
                value: _penaltiesEnabled,
                onChanged: (v) => setState(() => _penaltiesEnabled = v),
              ),
              ListTile(
                title: const Text('High Priority Deduction'),
                trailing: Text('$_highPenalty min'),
                onTap: () => setState(() => _highPenalty = _highPenalty == 10 ? 15 : 10),
              ),
              ListTile(
                title: const Text('Medium Priority Deduction'),
                trailing: Text('$_mediumPenalty min'),
              ),
              ListTile(
                title: const Text('Low Priority Deduction'),
                trailing: Text('$_lowPenalty min'),
              ),
              ListTile(
                title: const Text('Optional Task Deduction'),
                trailing: Text('$_optionalPenalty min'),
              ),
              ListTile(
                title: const Text('Max Daily Penalty Cap'),
                trailing: Text('$_maxDailyPenalty min'),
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
