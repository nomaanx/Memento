import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';

class DecisionJournalScreen extends ConsumerStatefulWidget {
  const DecisionJournalScreen({super.key});

  @override
  ConsumerState<DecisionJournalScreen> createState() =>
      _DecisionJournalScreenState();
}

class _DecisionJournalScreenState extends ConsumerState<DecisionJournalScreen> {
  List<Map<String, Object?>> _decisions = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDecisions();
  }

  String get _uid =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? 'local';

  Future<void> _loadDecisions() async {
    setState(() => _loading = true);
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'decision_logs',
        where: 'userId = ?',
        whereArgs: [_uid],
        orderBy: 'createdAt DESC',
      );
      if (mounted) {
        setState(() {
          _decisions = rows;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addDecisionDialog() async {
    final titleCtrl = TextEditingController();
    final decisionCtrl = TextEditingController();
    final riskCtrl = TextEditingController();
    int reviewDays = 30;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Log Decision & Pre-Mortem'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Decision Title'),
                ),
                const SizedBox(height: AppSpacing.s),
                TextField(
                  controller: decisionCtrl,
                  decoration: const InputDecoration(labelText: 'Decision & Reasoning'),
                ),
                const SizedBox(height: AppSpacing.s),
                TextField(
                  controller: riskCtrl,
                  decoration: const InputDecoration(labelText: 'Pre-Mortem Risk (What could fail?)'),
                ),
                const SizedBox(height: AppSpacing.m),
                Wrap(
                  spacing: AppSpacing.s,
                  children: [30, 60, 90].map((d) {
                    return ChoiceChip(
                      label: Text('+${d}d'),
                      selected: reviewDays == d,
                      onSelected: (_) => setDialogState(() => reviewDays = d),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final db = await DatabaseHelper.instance.database;
                final now = DateTime.now();
                await db.insert('decision_logs', {
                  'id': const Uuid().v4(),
                  'userId': _uid,
                  'entityType': 'ceo',
                  'entityId': null,
                  'title': titleCtrl.text.trim(),
                  'decision': decisionCtrl.text.trim(),
                  'reasoning': decisionCtrl.text.trim(),
                  'preMortemRisk': riskCtrl.text.trim(),
                  'reviewDate': now.add(Duration(days: reviewDays)).millisecondsSinceEpoch,
                  'outcomeNotes': null,
                  'status': 'pending',
                  'createdAt': now.millisecondsSinceEpoch,
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    decisionCtrl.dispose();
    riskCtrl.dispose();
    if (saved == true) _loadDecisions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MementoAppBar(
        title: 'Decision Journal & Pre-Mortem',
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Log Decision',
            onPressed: _addDecisionDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _decisions.isEmpty
              ? const Center(child: Text('No decisions logged yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  itemCount: _decisions.length,
                  itemBuilder: (context, index) {
                    final d = _decisions[index];
                    final reviewDt = DateTime.fromMillisecondsSinceEpoch(
                      (d['reviewDate'] as int?) ?? 0,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s),
                      child: MementoCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(d['title'] as String? ?? ''),
                          subtitle: Text(
                            'Risk: ${d['preMortemRisk'] ?? ''}\nReview: ${DateFormat.yMMMd().format(reviewDt)}',
                          ),
                          trailing: Text(d['status'] as String? ?? 'pending'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
