import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import '../providers/goal_provider.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  String _selectedFilter = 'all'; // 'all', 'active', 'completed'
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final goalsState = ref.watch(goalsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Goals & Targets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(goalsProvider.notifier).loadGoals(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateEditGoalDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search goals...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Row(
              children: [
                _buildFilterChip('all', 'All'),
                const SizedBox(width: AppSpacing.s),
                _buildFilterChip('active', 'Active'),
                const SizedBox(width: AppSpacing.s),
                _buildFilterChip('completed', 'Completed'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Expanded(
            child: goalsState.when(
              loading: () => const MementoLoadingState(),
              error: (e, _) => MementoErrorState(
                description: 'Failed to load goals: $e',
                onRetry: () => ref.read(goalsProvider.notifier).loadGoals(),
              ),
              data: (goals) {
                var filtered = goals.where((g) {
                  if (_selectedFilter == 'active' && g.isCompleted) return false;
                  if (_selectedFilter == 'completed' && !g.isCompleted) return false;
                  if (_searchQuery.isNotEmpty) {
                    final matchTitle = g.title.toLowerCase().contains(_searchQuery);
                    final matchDesc = g.description?.toLowerCase().contains(_searchQuery) ?? false;
                    return matchTitle || matchDesc;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return MementoEmptyState(
                    title: _searchQuery.isEmpty ? 'No goals yet' : 'No matching goals',
                    description: _searchQuery.isEmpty
                        ? 'Set ambitious targets and track your progress!'
                        : 'Try searching for something else.',
                    icon: Icons.flag_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.m),
                  itemBuilder: (context, index) {
                    final goal = filtered[index];
                    return _buildGoalCard(goal, theme);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = key),
      selectedColor: theme.colorScheme.primaryContainer,
      labelStyle: TextStyle(
        color: isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildGoalCard(Goal goal, ThemeData theme) {
    final progress = goal.progressPercentage;
    final percentText = '${(progress * 100).toInt()}%';

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    decoration: goal.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: goal.isCompleted
                      ? Colors.green.withValues(alpha: 0.15)
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  goal.isCompleted ? 'COMPLETED' : 'IN PROGRESS',
                  style: TextStyle(
                    color: goal.isCompleted ? Colors.green : theme.colorScheme.onPrimaryContainer,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20),
                onSelected: (val) {
                  if (val == 'edit') {
                    _showCreateEditGoalDialog(context, goal: goal);
                  } else if (val == 'progress') {
                    _showUpdateProgressDialog(context, goal);
                  } else if (val == 'delete') {
                    _deleteGoalWithConfirm(goal);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'progress', child: Text('Update Progress')),
                  const PopupMenuItem(value: 'edit', child: Text('Edit Goal')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Goal', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
          if (goal.description != null && goal.description!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              goal.description!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${goal.currentValue.toStringAsFixed(goal.currentValue.truncateToDouble() == goal.currentValue ? 0 : 1)} / ${goal.targetValue.toStringAsFixed(goal.targetValue.truncateToDouble() == goal.targetValue ? 0 : 1)} ${goal.unit ?? ''}',
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                percentText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: goal.isCompleted ? Colors.green : theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                goal.isCompleted ? Colors.green : theme.colorScheme.primary,
              ),
            ),
          ),
          if (goal.deadline != null) ...[
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                Icon(Icons.event_outlined, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                const SizedBox(width: 4),
                Text(
                  'Target: ${DateFormat.yMMMd().format(goal.deadline!)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _deleteGoalWithConfirm(Goal goal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "${goal.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(goalsProvider.notifier).deleteGoal(goal.id);
    }
  }

  Future<void> _showUpdateProgressDialog(BuildContext context, Goal goal) async {
    final controller = TextEditingController(text: goal.currentValue.toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Progress: ${goal.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Target: ${goal.targetValue} ${goal.unit ?? ''}'),
            const SizedBox(height: AppSpacing.m),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Current Value (${goal.unit ?? ''})',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val != null) {
                final isDone = val >= goal.targetValue;
                final updated = goal.copyWith(
                  currentValue: val,
                  status: isDone ? 'completed' : 'active',
                  updatedAt: DateTime.now(),
                );
                await ref.read(goalsProvider.notifier).updateGoal(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateEditGoalDialog(BuildContext context, {Goal? goal}) async {
    final titleController = TextEditingController(text: goal?.title ?? '');
    final descController = TextEditingController(text: goal?.description ?? '');
    final targetController = TextEditingController(text: goal?.targetValue.toString() ?? '100');
    final currentController = TextEditingController(text: goal?.currentValue.toString() ?? '0');
    final unitController = TextEditingController(text: goal?.unit ?? '%');
    DateTime? deadline = goal?.deadline;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(goal == null ? 'Create Goal' : 'Edit Goal'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Goal Title *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.m),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: targetController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Target Value *', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: TextField(
                          controller: unitController,
                          decoration: const InputDecoration(labelText: 'Unit (e.g. %, hrs)', border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: currentController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Current Progress', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event),
                    title: Text(deadline == null ? 'Set Target Deadline' : 'Deadline: ${DateFormat.yMMMd().format(deadline!)}'),
                    trailing: deadline != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setDialogState(() => deadline = null),
                          )
                        : null,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: deadline ?? DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now().add(const Duration(days: 3650)),
                      );
                      if (picked != null) {
                        setDialogState(() => deadline = picked);
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;
                  final target = double.tryParse(targetController.text.trim()) ?? 100.0;
                  final current = double.tryParse(currentController.text.trim()) ?? 0.0;
                  final unit = unitController.text.trim();
                  final userId = ref.read(authStateProvider.notifier).currentUser?.uid ?? 'anonymous';

                  if (goal == null) {
                    final newGoal = Goal(
                      id: const Uuid().v4(),
                      title: title,
                      description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                      targetValue: target,
                      currentValue: current,
                      unit: unit.isEmpty ? '%' : unit,
                      deadline: deadline,
                      status: current >= target ? 'completed' : 'active',
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                      userId: userId,
                    );
                    await ref.read(goalsProvider.notifier).addGoal(newGoal);
                  } else {
                    final updated = goal.copyWith(
                      title: title,
                      description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                      targetValue: target,
                      currentValue: current,
                      unit: unit.isEmpty ? '%' : unit,
                      deadline: deadline,
                      status: current >= target ? 'completed' : 'active',
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(goalsProvider.notifier).updateGoal(updated);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}
