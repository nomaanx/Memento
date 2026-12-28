import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/features/focus/domain/entities/daily_plan.dart';
import 'package:memento/features/focus/domain/entities/productivity_insight.dart';
import 'package:memento/features/analytics/domain/entities/focus_analytics_data.dart';
import 'package:memento/features/focus/presentation/providers/focus_intelligence_providers.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider.notifier).currentUser;
    final projectsState = ref.watch(projectsProvider);
    final tasksState = ref.watch(tasksProvider);
    final notesState = ref.watch(notesProvider);
    final timerState = ref.watch(focusTimerProvider);
    final focusAnalytics = ref.watch(focusAnalyticsProvider);
    final insights = ref.watch(productivityInsightsProvider);
    final dailyPlan = ref.watch(dailyPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, user?.displayName, theme),
              const SizedBox(height: AppSpacing.xl),

              // Active Session Banner if running or paused
              if (timerState.isRunning || timerState.isPaused) ...[
                _buildActiveSessionBanner(context, timerState, theme),
                const SizedBox(height: AppSpacing.l),
              ],

              _buildQuickCapture(context, theme),
              const SizedBox(height: AppSpacing.l),
              _buildProductivityModules(context, theme),
              const SizedBox(height: AppSpacing.xl),

              // Focus Intelligence Summary
              _buildFocusSummary(context, focusAnalytics, theme),
              const SizedBox(height: AppSpacing.xl),

              // Top Insight Teaser Card
              if (insights.isNotEmpty) ...[
                _buildTopInsightCard(context, insights.first, theme),
                const SizedBox(height: AppSpacing.xl),
              ],

              // Smart Daily Plan Section
              if (dailyPlan.recommendedTasks.isNotEmpty) ...[
                _buildSectionHeader(
                  context,
                  'Smart Daily Plan',
                  () => context.push('/focus'),
                  actionLabel: 'Focus Studio',
                ),
                const SizedBox(height: AppSpacing.m),
                _buildDailyPlanSection(context, dailyPlan, theme),
                const SizedBox(height: AppSpacing.xl),
              ],

              _buildSectionHeader(
                context,
                'Priority Focus',
                () => context.push('/tasks'),
              ),
              const SizedBox(height: AppSpacing.m),
              _buildTasksSection(tasksState, context, ref),
              const SizedBox(height: AppSpacing.xl),

              _buildSectionHeader(
                context,
                'Active Projects',
                () => context.push('/projects'),
              ),
              const SizedBox(height: AppSpacing.m),
              _buildProjectsSection(projectsState, context, ref),
              const SizedBox(height: AppSpacing.xl),

              _buildSectionHeader(
                context,
                'Recent Knowledge',
                () => context.push('/notes'),
              ),
              const SizedBox(height: AppSpacing.m),
              _buildNotesSection(notesState, context, ref),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String? name, ThemeData theme) {
    final now = DateTime.now();
    final formatter = DateFormat('EEEE, MMMM d');
    final formattedDate = formatter.format(now);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formattedDate.toUpperCase(),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Good morning, ${name ?? 'User'}',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        InkWell(
          onTap: () => context.push('/profile'),
          borderRadius: BorderRadius.circular(24),
          child: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            radius: 24,
            child: Icon(
              Icons.person_outline_rounded,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveSessionBanner(
    BuildContext context,
    FocusTimerState timerState,
    ThemeData theme,
  ) {
    final isPaused = timerState.isPaused;
    final bannerColor = isPaused ? Colors.amber.shade800 : theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
      decoration: BoxDecoration(
        color: bannerColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bannerColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bannerColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPaused ? Icons.pause_rounded : Icons.timer_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPaused ? 'Focus Session Paused' : 'Focus Session In Progress',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: bannerColor,
                  ),
                ),
                Text(
                  '${timerState.formattedRemainingTime} remaining (Elapsed: ${timerState.formattedElapsedTime})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: () => context.push('/focus'),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text('Open Studio'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCapture(BuildContext context, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _QuickCaptureButton(
            icon: Icons.check_circle_outline,
            label: 'Task',
            color: theme.colorScheme.primary,
            onTap: () => context.push('/tasks/create'),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: _QuickCaptureButton(
            icon: Icons.timer_outlined,
            label: 'Focus',
            color: Colors.deepOrange,
            onTap: () => context.push('/focus'),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: _QuickCaptureButton(
            icon: Icons.lightbulb_outline,
            label: 'Note',
            color: theme.colorScheme.secondary,
            onTap: () => context.push('/notes/create'),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: _QuickCaptureButton(
            icon: Icons.folder_outlined,
            label: 'Project',
            color: const Color(0xFFF59E0B),
            onTap: () => context.push('/projects'),
          ),
        ),
      ],
    );
  }

  Widget _buildProductivityModules(BuildContext context, ThemeData theme) {
    final modules = [
      {'label': 'AI Agent', 'icon': Icons.auto_awesome, 'route': '/intelligence', 'color': Colors.amber.shade800},
      {'label': 'Focus Studio', 'icon': Icons.timer_outlined, 'route': '/focus', 'color': Colors.deepOrange},
      {'label': 'Analytics', 'icon': Icons.insights_outlined, 'route': '/analytics', 'color': Colors.indigo},
      {'label': 'Calendar', 'icon': Icons.calendar_month_outlined, 'route': '/calendar', 'color': Colors.blue},
      {'label': 'Goals', 'icon': Icons.flag_outlined, 'route': '/goals', 'color': Colors.purple},
      {'label': 'Journal', 'icon': Icons.book_outlined, 'route': '/journal', 'color': Colors.teal},
      {'label': 'Documents', 'icon': Icons.attach_file_outlined, 'route': '/documents', 'color': Colors.orange},
      {'label': 'Explore', 'icon': Icons.explore_outlined, 'route': '/explore', 'color': Colors.green},
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: modules.length,
        separatorBuilder: (context, index) => const SizedBox(width: AppSpacing.s),
        itemBuilder: (context, index) {
          final m = modules[index];
          final color = m['color'] as Color;
          return ActionChip(
            avatar: Icon(m['icon'] as IconData, size: 16, color: color),
            label: Text(m['label'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            backgroundColor: color.withValues(alpha: 0.1),
            side: BorderSide(color: color.withValues(alpha: 0.3)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            onPressed: () => context.push(m['route'] as String),
          );
        },
      ),
    );
  }

  Widget _buildFocusSummary(
    BuildContext context,
    FocusAnalyticsData focusAnalytics,
    ThemeData theme,
  ) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Focus Intelligence',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              InkWell(
                onTap: () => context.push('/analytics'),
                child: Text(
                  'Analytics →',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          Row(
            children: [
              Expanded(
                child: _buildMiniStat(
                  'Today',
                  focusAnalytics.formattedTodayTime,
                  Icons.schedule_rounded,
                  theme.colorScheme.primary,
                  theme,
                ),
              ),
              Expanded(
                child: _buildMiniStat(
                  'This Week',
                  focusAnalytics.formattedWeekTime,
                  Icons.date_range_rounded,
                  Colors.teal,
                  theme,
                ),
              ),
              Expanded(
                child: _buildMiniStat(
                  'Streak',
                  '${focusAnalytics.currentStreakDays}d',
                  Icons.local_fire_department_rounded,
                  Colors.orange.shade800,
                  theme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(
    String label,
    String value,
    IconData icon,
    Color color,
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTopInsightCard(
    BuildContext context,
    ProductivityInsight insight,
    ThemeData theme,
  ) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lightbulb_outline, size: 18, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        insight.title,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () => context.push('/analytics'),
                      child: Text(
                        'Insights',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  insight.explanation,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyPlanSection(
    BuildContext context,
    DailyPlan dailyPlan,
    ThemeData theme,
  ) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: dailyPlan.recommendedTasks.length > 3 ? 3 : dailyPlan.recommendedTasks.length,
      separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.s),
      itemBuilder: (context, index) {
        final item = dailyPlan.recommendedTasks[index];
        final task = item.task;

        return MementoCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (item.isOverdue)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'OVERDUE',
                              style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          )
                        else if (item.isDueToday)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'DUE TODAY',
                              style: TextStyle(color: theme.colorScheme.primary, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        Expanded(
                          child: Text(
                            task.title,
                            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.primaryReason,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.timer_outlined, size: 20),
                tooltip: 'Focus on this task',
                onPressed: () {
                  context.push('/focus?taskId=${task.id}');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    VoidCallback onSeeAll, {
    String actionLabel = 'See All',
  }) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          child: Text(
            actionLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTasksSection(
    AsyncValue<List<AppTask>> tasksState,
    BuildContext context,
    WidgetRef ref,
  ) {
    return tasksState.when(
      loading: () => const MementoLoadingState(),
      error: (e, _) => MementoErrorState(
        description: 'Failed to load tasks.',
        onRetry: () => ref.read(tasksProvider.notifier).loadTasks(),
      ),
      data: (tasks) {
        final pendingTasks = tasks.where((t) => t.status != 'completed').toList();
        if (pendingTasks.isEmpty) {
          return const MementoEmptyState(
            title: 'No pending tasks',
            description: 'You\'re all caught up!',
            icon: Icons.check_circle_outline,
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pendingTasks.length > 3 ? 3 : pendingTasks.length,
          separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.s),
          itemBuilder: (context, index) {
            final task = pendingTasks[index];
            return MementoCard(
              onTap: () => context.push('/tasks/${task.id}'),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.radio_button_unchecked,
                      color: Theme.of(context).colorScheme.onSurface.withValues(
                        alpha: 0.4,
                      ),
                    ),
                    onPressed: () {
                      ref.read(tasksProvider.notifier).updateTask(
                        task.copyWith(status: 'completed'),
                      );
                    },
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (task.dueDate != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('MMM d').format(task.dueDate!),
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProjectsSection(
    AsyncValue<List<Project>> projectsState,
    BuildContext context,
    WidgetRef ref,
  ) {
    return projectsState.when(
      loading: () => const MementoLoadingState(),
      error: (e, _) => MementoErrorState(
        description: 'Failed to load projects.',
        onRetry: () => ref.read(projectsProvider.notifier).loadProjects(),
      ),
      data: (projects) {
        if (projects.isEmpty) {
          return const MementoEmptyState(
            title: 'No active projects',
            description: 'Create your first workspace.',
            icon: Icons.folder_open_outlined,
          );
        }
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: projects.length > 3 ? 3 : projects.length,
          separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.s),
          itemBuilder: (context, index) {
            final project = projects[index];
            return MementoCard(
              withAccent: true,
              onTap: () => context.push('/projects/${project.id}'),
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (project.description != null &&
                            project.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            project.description!,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNotesSection(
    AsyncValue<List<Note>> notesState,
    BuildContext context,
    WidgetRef ref,
  ) {
    return notesState.when(
      loading: () => const MementoLoadingState(),
      error: (e, _) => MementoErrorState(
        description: 'Failed to load notes.',
        onRetry: () => ref.read(notesProvider.notifier).loadNotes(),
      ),
      data: (notes) {
        if (notes.isEmpty) {
          return const MementoEmptyState(
            title: 'Your second brain starts here',
            description: 'Capture your first idea.',
            icon: Icons.lightbulb_outline,
          );
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.m,
            mainAxisSpacing: AppSpacing.m,
            childAspectRatio: 1.2,
          ),
          itemCount: notes.length > 4 ? 4 : notes.length,
          itemBuilder: (context, index) {
            final note = notes[index];
            return MementoCard(
              onTap: () => context.push('/notes/${note.id}'),
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          note.title,
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Expanded(
                    child: Text(
                      note.content,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _QuickCaptureButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickCaptureButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MementoCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.s),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
