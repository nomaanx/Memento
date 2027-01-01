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

class RoutineScreen extends ConsumerStatefulWidget {
  const RoutineScreen({super.key});

  @override
  ConsumerState<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends ConsumerState<RoutineScreen> {
  List<Map<String, Object?>> _blocks = const [];
  Set<String> _completedBlockIdsToday = {};
  bool _loading = true;
  int _socialCapMinutes = 30;
  final int _socialUsedMinutes = 0;

  @override
  void initState() {
    super.initState();
    _loadRoutine();
  }

  String get _uid =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? 'local';

  int get _todayKey {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  }

  Future<void> _loadRoutine() async {
    setState(() => _loading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      final blocks = await db.query(
        'routine_blocks',
        where: 'userId = ?',
        whereArgs: [_uid],
        orderBy: 'startMinutes ASC',
      );
      final logs = await db.query(
        'routine_logs',
        where: 'userId = ? AND date = ? AND status = ?',
        whereArgs: [_uid, _todayKey, 'completed'],
      );
      if (mounted) {
        setState(() {
          _blocks = blocks;
          _completedBlockIdsToday =
              logs.map((l) => l['blockId'] as String).toSet();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleBlock(Map<String, Object?> block, bool checked) async {
    final blockId = block['id'] as String;
    final duration = (block['durationMinutes'] as int?) ?? 20;
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    if (checked) {
      await db.insert('routine_logs', {
        'id': const Uuid().v4(),
        'userId': _uid,
        'blockId': blockId,
        'date': _todayKey,
        'actualMinutes': duration,
        'status': 'completed',
        'createdAt': now,
      });
    } else {
      await db.delete(
        'routine_logs',
        where: 'userId = ? AND blockId = ? AND date = ?',
        whereArgs: [_uid, blockId, _todayKey],
      );
    }
    await _loadRoutine();
  }

  Future<void> _showBlockActionSheet(Map<String, Object?> block, bool isDone) async {
    final title = block['title'] as String? ?? 'Block';
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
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
            Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: '1-line outcome proof or excuse reason',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _toggleBlock(block, true);
                    },
                    child: const Text('Complete with Proof'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _toggleBlock(block, false);
                  },
                  child: const Text('Missed (-5m)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();
    final total = _blocks.length;
    final done = _completedBlockIdsToday.length;
    final scorePct = total == 0 ? 0 : ((done / total) * 100).round();
    final accounted = _blocks
        .where((b) => _completedBlockIdsToday.contains(b['id']))
        .fold<int>(0, (s, b) => s + ((b['durationMinutes'] as int?) ?? 0));
    final missing = FounderMetricsUtils.computeMissingTimeMinutes(
      totalCapacityMinutes: 960,
      accountedMinutes: accounted,
    );

    return Scaffold(
      appBar: const MementoAppBar(title: '16h Routine, Salah & Screen Time'),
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
                        'Today\'s Routine Score: $scorePct% ($done/$total)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scorePct >= 70 ? semantic?.completed : null,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${DateFormat.yMMMd().format(DateTime.now())} • Accounted: ${accounted}m • Missing: ${missing}m',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                if (_blocks.isEmpty)
                  const MementoCard(
                    child: Text('No routine blocks seeded yet for this account.'),
                  )
                else
                  ..._blocks.map((b) {
                    final id = b['id'] as String;
                    final title = b['title'] as String? ?? 'Block';
                    final mins = (b['durationMinutes'] as int?) ?? 20;
                    final isDone = _completedBlockIdsToday.contains(id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s),
                      child: MementoCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            isDone ? Icons.verified : Icons.play_circle_outline,
                            color: isDone
                                ? const Color(0xFF166534)
                                : const Color(0xFFE85D2A),
                          ),
                          title: Text(title),
                          subtitle: Text('$mins min • ${isDone ? "COMPLETED_WITH_PROOF" : "UPCOMING"}'),
                          trailing: FilledButton.tonal(
                            onPressed: () => _showBlockActionSheet(b, isDone),
                            child: Text(isDone ? 'Done' : 'Complete'),
                          ),
                          onTap: () => _showBlockActionSheet(b, isDone),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: AppSpacing.l),
                MementoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Social Media Budget: $_socialUsedMinutes / $_socialCapMinutes min',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Slider(
                        value: _socialCapMinutes.toDouble(),
                        min: 0,
                        max: 120,
                        divisions: 12,
                        onChanged: (v) =>
                            setState(() => _socialCapMinutes = v.round()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
