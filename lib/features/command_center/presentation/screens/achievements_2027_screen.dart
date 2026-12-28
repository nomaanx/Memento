import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/command_center/domain/founder_metrics_utils.dart';

class Achievements2027Screen extends ConsumerStatefulWidget {
  const Achievements2027Screen({super.key});

  @override
  ConsumerState<Achievements2027Screen> createState() =>
      _Achievements2027ScreenState();
}

class _Achievements2027ScreenState
    extends ConsumerState<Achievements2027Screen> {
  double _totalRevenue = 0.0;
  double _unresolvedPenalty = 0.0;
  List<Map<String, Object?>> _gateLogs = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String get _uid =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? 'local';

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      final revRows = await db.query(
        'revenue_entries',
        where: 'userId = ?',
        whereArgs: [_uid],
      );
      final penRows = await db.query(
        'penalty_ledger',
        where: 'userId = ? AND status = ?',
        whereArgs: [_uid, 'unresolved'],
      );
      final logs = await db.query(
        'completion_gate_logs',
        where: 'userId = ?',
        whereArgs: [_uid],
        orderBy: 'createdAt DESC',
        limit: 20,
      );

      double revSum = 0;
      for (final r in revRows) {
        revSum += (r['amount'] as num?)?.toDouble() ?? 0.0;
      }
      double penSum = 0;
      for (final p in penRows) {
        penSum += (p['amount'] as num?)?.toDouble() ?? 0.0;
      }

      if (mounted) {
        setState(() {
          _totalRevenue = revSum;
          _unresolvedPenalty = penSum;
          _gateLogs = logs;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logRevenueDialog() async {
    final amountCtrl = TextEditingController();
    final sourceCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Revenue'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: sourceCtrl,
              decoration: const InputDecoration(labelText: 'Source / Client'),
            ),
            const SizedBox(height: AppSpacing.s),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text.trim());
              if (amt != null && amt > 0 && sourceCtrl.text.trim().isNotEmpty) {
                final db = await DatabaseHelper.instance.database;
                final now = DateTime.now().millisecondsSinceEpoch;
                await db.insert('revenue_entries', {
                  'id': const Uuid().v4(),
                  'userId': _uid,
                  'productId': null,
                  'source': sourceCtrl.text.trim(),
                  'amount': amt,
                  'date': now,
                  'notes': null,
                  'createdAt': now,
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    amountCtrl.dispose();
    sourceCtrl.dispose();
    if (saved == true) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();
    final stats = FounderMetricsUtils.compute1MTargetStats(
      currentRevenue: _totalRevenue,
    );
    final numFmt = NumberFormat.decimalPattern();

    return Scaffold(
      appBar: MementoAppBar(
        title: '2027 Achievements & 1M Target',
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Log Revenue',
            onPressed: _logRevenueDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: [
                MementoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1,000,000 by Dec 31, 2027',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${stats.daysRemaining} days remaining • Logged: ${numFmt.format(stats.currentRevenue.round())}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                      LinearProgressIndicator(
                        value: (stats.currentRevenue / stats.targetAmount).clamp(0.0, 1.0),
                        minHeight: 8,
                      ),
                      const SizedBox(height: AppSpacing.m),
                      Wrap(
                        spacing: AppSpacing.l,
                        runSpacing: AppSpacing.s,
                        children: [
                          Text(
                            'Req Daily: ${numFmt.format(stats.requiredDailyRunRate.round())}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            'Req Monthly: ${numFmt.format(stats.requiredMonthlyRunRate.round())}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            stats.isAhead ? 'Ahead of Pace' : 'Behind Pace',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: stats.isAhead ? semantic?.completed : semantic?.urgent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                if (_unresolvedPenalty > 0) ...[
                  MementoCard(
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: semantic?.urgent),
                        const SizedBox(width: AppSpacing.m),
                        Expanded(
                          child: Text(
                            'Unresolved Accountability Penalty: ${numFmt.format(_unresolvedPenalty.round())}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: semantic?.urgent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                ],
                Text(
                  'Verified Achievements Ledger',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.s),
                if (_gateLogs.isEmpty)
                  const MementoCard(
                    child: Text('No verified completions logged yet. Complete a task through the Strict Gate (>= 7.0/10).'),
                  )
                else
                  ..._gateLogs.map((log) {
                    final score = (log['score'] as num?)?.toDouble() ?? 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s),
                      child: MementoCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${log['entityType']} • ${log['roleTag']}'),
                          subtitle: Text(log['feedback'] as String? ?? ''),
                          trailing: Text(
                            '${score.toStringAsFixed(1)}/10',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: semantic?.completed,
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
