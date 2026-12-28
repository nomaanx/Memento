import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/tasks/presentation/widgets/complete_task_dialog.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:intl/intl.dart';

import 'package:memento/features/projects/presentation/providers/project_provider.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String? _selectedProjectId = 'all';
  String? _selectedPriority = 'all';

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksProvider);
    final projectsState = ref.watch(projectsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_off),
            onPressed: () {
              setState(() {
                _selectedProjectId = 'all';
                _selectedPriority = 'all';
              });
            },
            tooltip: 'Clear filters',
          ),
        ],
      ),
      body: tasksState.when(
        loading: () => const MementoLoadingState(message: 'Loading tasks...'),
        error: (e, _) => MementoErrorState(
          description: 'Could not load your tasks.',
          onRetry: () => ref.read(tasksProvider.notifier).loadTasks(),
        ),
        data: (allTasks) {
          final tasks = allTasks.where((t) {
            if (_selectedProjectId != 'all') {
              if (_selectedProjectId == 'none') {
                if (t.projectId != null) return false;
              } else {
                if (t.projectId != _selectedProjectId) return false;
              }
            }
            if (_selectedPriority != null && _selectedPriority != 'all') {
              final taskPriority = (t.priority ?? '').trim().toLowerCase();
              final selected = _selectedPriority!.trim().toLowerCase();
              if (taskPriority != selected) return false;
            }
            return true;
          }).toList();

          if (tasks.isEmpty && allTasks.isEmpty) {
            return MementoEmptyState(
              title: 'No tasks yet',
              description: 'Capture something you need to get done.',
              icon: Icons.check_circle_outline,
              action: ElevatedButton.icon(
                onPressed: () => context.push('/tasks/create'),
                icon: const Icon(Icons.add),
                label: const Text('New Task'),
              ),
            );
          }

          final pendingTasks = tasks.where((t) => t.status != 'completed').toList();
          final completedTasks = tasks.where((t) => t.status == 'completed').toList();

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedProjectId,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
                            border: OutlineInputBorder(),
                            labelText: 'Project',
                          ),
                          items: [
                            const DropdownMenuItem(value: 'all', child: Text('All projects', overflow: TextOverflow.ellipsis)),
                            const DropdownMenuItem(value: 'none', child: Text('No project', overflow: TextOverflow.ellipsis)),
                            if (projectsState.hasValue)
                              ...projectsState.value!.map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name, overflow: TextOverflow.ellipsis),
                              )),
                          ],
                          onChanged: (value) => setState(() => _selectedProjectId = value),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedPriority,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
                            border: OutlineInputBorder(),
                            labelText: 'Priority',
                          ),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('All priorities', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'Low', child: Text('Low', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'Medium', child: Text('Medium', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'High', child: Text('High', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'Urgent', child: Text('Urgent', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (value) => setState(() => _selectedPriority = value ?? 'all'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (tasks.isEmpty && allTasks.isNotEmpty)
                SliverFillRemaining(
                  child: MementoEmptyState(
                    title: 'No matches found',
                    description: 'Try adjusting your filters.',
                    icon: Icons.search_off,
                  ),
                ),
              if (pendingTasks.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.m, AppSpacing.l, AppSpacing.s),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Pending',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.xs),
                      child: TaskCard(task: pendingTasks[index]),
                    ),
                    childCount: pendingTasks.length,
                  ),
                ),
              ],
              if (completedTasks.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.xl, AppSpacing.l, AppSpacing.s),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Completed',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.xs),
                      child: TaskCard(task: completedTasks[index]),
                    ),
                    childCount: completedTasks.length,
                  ),
                ),
              ],
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/tasks/create'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TaskCard extends ConsumerWidget {
  final AppTask task;

  const TaskCard({required this.task, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isCompleted = task.status == 'completed';

    return MementoCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.s),
      onTap: () {
        context.push('/tasks/${task.id}');
      },
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isCompleted ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            onPressed: isCompleted
                ? null
                : () {
                    showCompleteTaskConfirmationDialog(
                      context: context,
                      ref: ref,
                      task: task,
                    );
                  },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: isCompleted ? FontWeight.w500 : FontWeight.w600,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    color: isCompleted ? theme.colorScheme.onSurface.withValues(alpha: 0.5) : theme.colorScheme.onSurface,
                  ),
                ),
                if (task.dueDate != null || task.priority != null) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: AppSpacing.m,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (task.dueDate != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 12,
                              color: TaskDueDateUtils.isTaskOverdue(task)
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                TaskDueDateUtils.hasExplicitDueTime(task.dueDate!)
                                    ? '${DateFormat('MMM d').format(task.dueDate!.toLocal())} • ${DateFormat.jm().format(task.dueDate!.toLocal())}'
                                    : DateFormat('MMM d').format(task.dueDate!.toLocal()),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: TaskDueDateUtils.isTaskOverdue(task)
                                      ? theme.colorScheme.error
                                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      if (task.priority != null && !isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            task.priority!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
            onSelected: (value) {
              if (value == 'edit') {
                context.push('/tasks/${task.id}/edit', extra: task);
              } else if (value == 'delete') {
                ref.read(tasksProvider.notifier).deleteTask(task.id);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [Icon(Icons.edit_outlined, size: 20), SizedBox(width: 8), Text('Edit')],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [Icon(Icons.delete_outline, color: Colors.red, size: 20), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
