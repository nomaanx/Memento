import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memento/core/data/january_2027_plan_seeder.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';

class January2027Screen extends ConsumerStatefulWidget {
  const January2027Screen({super.key});

  @override
  ConsumerState<January2027Screen> createState() => _January2027ScreenState();
}

class _January2027ScreenState extends ConsumerState<January2027Screen> {
  List<Map<String, Object?>> _workstreams = const [];
  List<Map<String, Object?>> _activities = const [];
  List<Map<String, Object?>> _weeks = const [];
  bool _loading = true;
  String? _error;

  String get _uid =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? 'local';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = await DatabaseHelper.instance.database;
      await January2027PlanSeeder.seedIfNeeded(db, _uid);
      final ws = await db.query(
        'monthly_workstream_targets',
        where: 'userId = ? AND monthKey = ?',
        whereArgs: [_uid, January2027PlanSeeder.monthKey],
        orderBy: 'priorityOrder ASC',
      );
      final acts = await db.query(
        'monthly_activity_targets',
        where: 'userId = ? AND monthKey = ?',
        whereArgs: [_uid, January2027PlanSeeder.monthKey],
      );
      final wks = await db.query(
        'january_weekly_targets',
        where: 'userId = ?',
        whereArgs: [_uid],
        orderBy: 'startDate ASC',
      );
      if (!mounted) return;
      setState(() {
        _workstreams = ws;
        _activities = acts;
        _weeks = wks;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _showLogSheet(Map<String, Object?> ws) async {
    final hoursCtrl = TextEditingController(text: '1.0');
    final deliverableCtrl = TextEditingController();
    final wsName = ws['workstream'] as String? ?? '';
    final wsId = ws['id'] as String? ?? '';
    final matchingActs = _activities
        .where((a) => a['workstream'] == wsName)
        .toList();
    String? selectedActId =
        matchingActs.isNotEmpty ? matchingActs.first['id'] as String? : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log Hours · $wsName',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (matchingActs.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: selectedActId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Sub-activity',
                    border: OutlineInputBorder(),
                  ),
                  items: matchingActs
                      .map(
                        (a) => DropdownMenuItem<String>(
                          value: a['id'] as String?,
                          child: Text(
                            a['activityName'] as String? ?? '',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSheetState(() => selectedActId = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: hoursCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Hours (e.g. 2.5)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deliverableCtrl,
                decoration: const InputDecoration(
                  labelText: '1-line deliverable / proof (required)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final hrs = double.tryParse(hoursCtrl.text.trim()) ?? 0;
                    final deliv = deliverableCtrl.text.trim();
                    if (hrs <= 0 || deliv.isEmpty) return;
                    final db = await DatabaseHelper.instance.database;
                    await January2027PlanSeeder.logHours(
                      db: db,
                      userId: _uid,
                      workstreamId: wsId,
                      workstreamName: wsName,
                      activityId: selectedActId,
                      hours: hrs,
                      deliverableSummary: deliv,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    await _load();
                  },
                  child: const Text('Save Hours & Deliverable'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset January 2027 Tracker?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Type RESET JAN to clear logged hours and restore 352h targets.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                hintText: 'RESET JAN',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim() == 'RESET JAN'),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final db = await DatabaseHelper.instance.database;
      await January2027PlanSeeder.resetTracker(db, _uid);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    double totalLogged = 0;
    double bizLogged = 0;
    double bcaLogged = 0;
    for (final ws in _workstreams) {
      final logged = (ws['loggedHours'] as num?)?.toDouble() ?? 0;
      totalLogged += logged;
      if (ws['category'] == 'education') {
        bcaLogged += logged;
      } else {
        bizLogged += logged;
      }
    }

    return Scaffold(
      appBar: MementoAppBar(
        title: 'January 2027 (352h)',
        actions: [
          IconButton(
            tooltip: 'Reset January Tracker',
            icon: const Icon(Icons.restart_alt),
            onPressed: _confirmReset,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    MementoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${totalLogged.toStringAsFixed(1)} / 352.0h',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: (totalLogged / 352.0).clamp(0.0, 1.0),
                            color: const Color(0xFFE85D2A),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Business/Product: ${bizLogged.toStringAsFixed(1)} / 312h • BCA: ${bcaLogged.toStringAsFixed(1)} / 40h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '26 working days • 5 protected Sundays (Jan 3, 10, 17, 24, 31)',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    MementoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SignalFoundry Jan Sales KPIs',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Prospects 0/100–140 · Outreach 0/60–80 · Follow-ups 0/60–80 · Discovery 0/4–8',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '10 WORKSTREAMS (352H)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFE85D2A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._workstreams.map((ws) {
                      final name = ws['workstream'] as String? ?? '';
                      final target = (ws['targetHours'] as num?)?.toDouble() ?? 0;
                      final logged = (ws['loggedHours'] as num?)?.toDouble() ?? 0;
                      final note = ws['outcomeNote'] as String? ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: MementoCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${logged.toStringAsFixed(1)} / ${target.toStringAsFixed(0)}h',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                value: target > 0 ? (logged / target).clamp(0.0, 1.0) : 0,
                                color: const Color(0xFF166534),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      note,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _showLogSheet(ws),
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('Log'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    Text(
                      '5 WEEKLY OUTCOMES',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFE85D2A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._weeks.map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: MementoCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(w['weekLabel'] as String? ?? ''),
                            subtitle: Text(w['mainOutcome'] as String? ?? ''),
                            trailing: Text(
                              (w['status'] as String? ?? 'pending').toUpperCase(),
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
