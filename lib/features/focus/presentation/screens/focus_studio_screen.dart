import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

class FocusStudioScreen extends ConsumerStatefulWidget {
  final String? initialTaskId;
  final String? initialProjectId;

  const FocusStudioScreen({
    super.key,
    this.initialTaskId,
    this.initialProjectId,
  });

  @override
  ConsumerState<FocusStudioScreen> createState() => _FocusStudioScreenState();
}

class _FocusStudioScreenState extends ConsumerState<FocusStudioScreen> {
  bool _initializedParams = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedParams) {
      _initializedParams = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final timerState = ref.read(focusTimerProvider);
        if (!timerState.isRunning && !timerState.isPaused) {
          if (widget.initialTaskId != null) {
            final tasks = ref.read(tasksProvider).value ?? [];
            final task = tasks.where((t) => t.id == widget.initialTaskId).firstOrNull;
            ref.read(focusTimerProvider.notifier).selectTask(
                  widget.initialTaskId,
                  projectId: task?.projectId ?? widget.initialProjectId,
                );
          } else if (widget.initialProjectId != null) {
            ref.read(focusTimerProvider.notifier).selectProject(widget.initialProjectId);
          }
        }
      });
    }
  }

  void _showCustomDurationDialog(BuildContext context) {
    final controller = TextEditingController(text: '30');
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Custom Focus Duration'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Duration (Minutes)',
              hintText: 'e.g. 35',
              suffixText: 'min',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final mins = int.tryParse(controller.text.trim());
                if (mins != null && mins > 0 && mins <= 360) {
                  ref.read(focusTimerProvider.notifier).selectDuration(mins * 60);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Set Duration'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerState = ref.watch(focusTimerProvider);
    final historyAsync = ref.watch(focusSessionHistoryProvider);
    final tasksAsync = ref.watch(tasksProvider);
    final projectsAsync = ref.watch(projectsProvider);
    final theme = Theme.of(context);

    final tasks = tasksAsync.value ?? [];
    final projects = projectsAsync.value ?? [];

    final selectedTask = tasks.where((t) => t.id == timerState.selectedTaskId).firstOrNull;
    final selectedProject = projects.where((p) => p.id == timerState.selectedProjectId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Studio'),
        actions: [
          if (!timerState.isRunning && !timerState.isPaused)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Reset Timer',
              onPressed: () => ref.read(focusTimerProvider.notifier).reset(),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (timerState.isCompletedSummaryVisible) ...[
              _buildCompletionSummaryCard(context, timerState, theme),
              const SizedBox(height: AppSpacing.l),
            ],

            // Main Timer Visualization Card
            _buildTimerCard(context, timerState, selectedTask, selectedProject, theme),
            const SizedBox(height: AppSpacing.l),

            // Controls & Target Selector Card
            if (!timerState.isRunning && !timerState.isPaused) ...[
              _buildDurationSelector(timerState, theme),
              const SizedBox(height: AppSpacing.l),
              _buildContextSelector(timerState, tasks, projects, theme),
              const SizedBox(height: AppSpacing.l),
            ],

            // Action Buttons
            _buildActionControls(timerState, theme),
            const SizedBox(height: AppSpacing.xxl),

            // Recent Sessions History Header & List
            _buildHistorySection(historyAsync, tasks, projects, theme),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerCard(
    BuildContext context,
    FocusTimerState timerState,
    dynamic selectedTask,
    dynamic selectedProject,
    ThemeData theme,
  ) {
    final statusColor = timerState.isRunning
        ? theme.colorScheme.primary
        : (timerState.isPaused ? Colors.amber.shade700 : theme.colorScheme.outline);

    final statusText = timerState.isRunning
        ? 'IN FOCUS'
        : (timerState.isPaused ? 'PAUSED' : 'READY TO FOCUS');

    final targetName = selectedTask != null
        ? selectedTask.title as String
        : (selectedProject != null ? selectedProject.name as String : null);

    return MementoCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl, horizontal: AppSpacing.l),
      child: Column(
        children: [
          // Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
          if (targetName != null) ...[
            const SizedBox(height: AppSpacing.s),
            Chip(
              avatar: Icon(
                selectedTask != null ? Icons.check_circle_outline : Icons.folder_outlined,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              label: Text(
                targetName,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.08),
              side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
              visualDensity: VisualDensity.compact,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),

          // Circular Timer Dial
          SizedBox(
            width: 230,
            height: 230,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 210,
                  height: 210,
                  child: CircularProgressIndicator(
                    value: timerState.progress,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      timerState.isPaused ? Colors.amber.shade700 : theme.colorScheme.primary,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timerState.formattedRemainingTime,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Elapsed: ${timerState.formattedElapsedTime}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.l),

          // Interruption indicator if paused or resumed
          if (timerState.interruptionCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                '${timerState.interruptionCount} pause${timerState.interruptionCount > 1 ? 's' : ''} recorded',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: Colors.amber.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDurationSelector(FocusTimerState timerState, ThemeData theme) {
    final durations = [
      {'label': '25 min', 'seconds': 25 * 60},
      {'label': '45 min', 'seconds': 45 * 60},
      {'label': '60 min', 'seconds': 60 * 60},
    ];

    final isStandard = durations.any((d) => d['seconds'] == timerState.plannedDurationSeconds);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SESSION DURATION',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.s),
        Row(
          children: [
            ...durations.map((d) {
              final isSelected = timerState.plannedDurationSeconds == d['seconds'];
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    selected: isSelected,
                    label: Center(
                      child: Text(
                        d['label'] as String,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                    onSelected: (_) {
                      ref
                          .read(focusTimerProvider.notifier)
                          .selectDuration(d['seconds'] as int);
                    },
                  ),
                ),
              );
            }),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ActionChip(
                  avatar: const Icon(Icons.tune_rounded, size: 16),
                  label: Center(
                    child: Text(
                      isStandard
                          ? 'Custom'
                          : '${timerState.plannedDurationSeconds ~/ 60}m',
                      style: TextStyle(
                        fontWeight: !isStandard ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  onPressed: () => _showCustomDurationDialog(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContextSelector(
    FocusTimerState timerState,
    List<dynamic> tasks,
    List<dynamic> projects,
    ThemeData theme,
  ) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link_rounded, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Focus Target & Association',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),

          // Task Selector
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: timerState.selectedTaskId,
            decoration: const InputDecoration(
              labelText: 'Select Task (Optional)',
              prefixIcon: Icon(Icons.check_circle_outline, size: 20),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No Task (Free Focus)'),
              ),
              ...tasks.map(
                (task) => DropdownMenuItem<String?>(
                  value: task.id as String,
                  child: Text(
                    task.title as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (taskId) {
              if (taskId == null) {
                ref.read(focusTimerProvider.notifier).selectTask(null);
              } else {
                final task = tasks.where((t) => t.id == taskId).firstOrNull;
                ref
                    .read(focusTimerProvider.notifier)
                    .selectTask(taskId, projectId: task?.projectId);
              }
            },
          ),
          const SizedBox(height: AppSpacing.m),

          // Project Selector
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: timerState.selectedProjectId,
            decoration: const InputDecoration(
              labelText: 'Select Project (Optional)',
              prefixIcon: Icon(Icons.folder_outlined, size: 20),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No Project'),
              ),
              ...projects.map(
                (p) => DropdownMenuItem<String?>(
                  value: p.id as String,
                  child: Text(
                    p.name as String,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (projectId) {
              ref.read(focusTimerProvider.notifier).selectProject(projectId);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionControls(FocusTimerState timerState, ThemeData theme) {
    if (timerState.isRunning) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: () => ref.read(focusTimerProvider.notifier).pauseSession(),
              icon: const Icon(Icons.pause_rounded),
              label: const Text('Pause Focus'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.amber.shade800,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => ref.read(focusTimerProvider.notifier).completeSession(),
              icon: const Icon(Icons.check_rounded, color: Colors.green),
              label: const Text('Complete', style: TextStyle(color: Colors.green)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.green),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.red),
            tooltip: 'Cancel Session',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cancel Session?'),
                  content: const Text('This will cancel the active focus session. Partial time will be noted.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep Focusing'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Cancel Session'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                ref.read(focusTimerProvider.notifier).cancelSession();
              }
            },
          ),
        ],
      );
    }

    if (timerState.isPaused) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: () => ref.read(focusTimerProvider.notifier).resumeSession(),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume Focus'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => ref.read(focusTimerProvider.notifier).completeSession(),
              icon: const Icon(Icons.check_rounded, color: Colors.green),
              label: const Text('Finish Now', style: TextStyle(color: Colors.green)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.green),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.red),
            tooltip: 'Cancel Session',
            onPressed: () {
              ref.read(focusTimerProvider.notifier).cancelSession();
            },
          ),
        ],
      );
    }

    // Idle
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => ref.read(focusTimerProvider.notifier).startSession(),
        icon: const Icon(Icons.play_arrow_rounded, size: 24),
        label: const Text(
          'Start Focus Session',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }

  Widget _buildCompletionSummaryCard(
    BuildContext context,
    FocusTimerState timerState,
    ThemeData theme,
  ) {
    final session = timerState.lastCompletedSession;
    final durationText = session?.formattedActualDuration ??
        '${timerState.elapsedSeconds ~/ 60}m';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.s),
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 20),
              ),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Focus Session Completed!',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                    Text(
                      '$durationText of deep focused work recorded and saved.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () =>
                    ref.read(focusTimerProvider.notifier).dismissCompletionSummary(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
    AsyncValue<List<FocusSession>> historyAsync,
    List<dynamic> tasks,
    List<dynamic> projects,
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'RECENT SESSIONS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: theme.colorScheme.primary,
              ),
            ),
            historyAsync.maybeWhen(
              data: (list) => Text(
                '${list.length} logged',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        historyAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.l),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (e, _) => Center(
            child: Text('Error loading history: $e'),
          ),
          data: (sessions) {
            if (sessions.isEmpty) {
              return const MementoEmptyState(
                title: 'No focus sessions yet',
                description: 'Complete your first session above to build your productivity history.',
                icon: Icons.timer_outlined,
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sessions.length > 8 ? 8 : sessions.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.s),
              itemBuilder: (context, index) {
                final s = sessions[index];
                final task = tasks.where((t) => t.id == s.taskId).firstOrNull;
                final project = projects.where((p) => p.id == s.projectId).firstOrNull;

                final targetLabel = task != null
                    ? task.title
                    : (project != null ? project.name : 'Free Focus');

                final isCancelled = s.isCancelled;
                final statusColor = isCancelled ? Colors.red : Colors.green;

                return MementoCard(
                  padding: const EdgeInsets.all(AppSpacing.m),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCancelled ? Icons.close_rounded : Icons.timer_rounded,
                          size: 18,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              targetLabel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat.yMMMd().add_jm().format(s.startTime),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            s.formattedActualDuration,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                          if (s.interruptionCount > 0)
                            Text(
                              '${s.interruptionCount} pause${s.interruptionCount > 1 ? 's' : ''}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.amber.shade800,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
