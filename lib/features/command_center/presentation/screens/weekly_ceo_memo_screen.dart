import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

class WeeklyCeoMemoScreen extends ConsumerStatefulWidget {
  const WeeklyCeoMemoScreen({super.key});

  @override
  ConsumerState<WeeklyCeoMemoScreen> createState() => _WeeklyCeoMemoScreenState();
}

class _WeeklyCeoMemoScreenState extends ConsumerState<WeeklyCeoMemoScreen> {
  final List<TextEditingController> _betControllers = List.generate(
    3,
    (_) => TextEditingController(),
  );
  bool _locking = false;

  @override
  void dispose() {
    for (final c in _betControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _lockMondayBets() async {
    final user = ref.read(authStateProvider.notifier).currentUser;
    if (user == null) return;
    final bets = _betControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (bets.isEmpty) return;

    setState(() => _locking = true);
    try {
      final now = DateTime.now();
      final daysUntilMonday = (DateTime.monday - now.weekday + 7) % 7;
      final monday = DateTime(now.year, now.month, now.day)
          .add(Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday, hours: 9));

      for (final bet in bets) {
        await ref.read(tasksProvider.notifier).addTask(
              AppTask(
                id: const Uuid().v4(),
                userId: user.uid,
                title: '[Monday Bet] $bet',
                priority: 'Urgent',
                status: 'pending',
                dueDate: monday,
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Locked ${bets.length} bet(s) into Monday Tasks.')),
      );
    } finally {
      if (mounted) setState(() => _locking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: const MementoAppBar(title: 'Sunday CEO Board Meeting'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '3 Non-Negotiable Next-Week Bets',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.m),
                for (int i = 0; i < 3; i++) ...[
                  TextField(
                    controller: _betControllers[i],
                    decoration: InputDecoration(
                      labelText: 'Bet ${i + 1}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                ],
                const SizedBox(height: AppSpacing.s),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _locking ? null : _lockMondayBets,
                    child: Text(_locking ? 'Locking...' : 'Lock into Monday Tasks'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
