import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/analytics/domain/entities/analytics_data.dart';
import 'package:memento/features/analytics/domain/entities/focus_analytics_data.dart';
import 'package:memento/features/focus/domain/entities/productivity_insight.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import '../providers/analytics_provider.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  HeatmapDayCell? _selectedHeatmapCell;

  @override
  Widget build(BuildContext context) {
    final analytics = ref.watch(analyticsProvider);
    final focusAnalytics = ref.watch(focusAnalyticsProvider);
    final insights = ref.watch(productivityInsightsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productivity Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Analytics',
            onPressed: () {
              ref.invalidate(allFocusSessionsProvider);
              ref.invalidate(tasksProvider);
              ref.invalidate(projectsProvider);
              ref.invalidate(goalsProvider);
              ref.invalidate(notesProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.timer_outlined),
            tooltip: 'Open Focus Studio',
            onPressed: () => context.push('/focus'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allFocusSessionsProvider);
          ref.invalidate(tasksProvider);
          ref.invalidate(projectsProvider);
          ref.invalidate(goalsProvider);
          ref.invalidate(notesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (analytics.totalTasks == 0 &&
                  analytics.totalProjects == 0 &&
                  focusAnalytics.completedSessionsCount == 0) ...[
                _buildFirstUseState(context, theme),
              ] else ...[
                // Focus Intelligence Section
            _buildSectionTitle('FOCUS INTELLIGENCE OVERVIEW', theme),
            const SizedBox(height: AppSpacing.s),
            _buildFocusMetricsGrid(focusAnalytics, theme),
            const SizedBox(height: AppSpacing.xl),

            // Daily Focus Trend (Last 7 Days)
            _buildSectionTitle('DAILY FOCUS TIME (LAST 7 DAYS)', theme),
            const SizedBox(height: AppSpacing.s),
            _buildDailyFocusBarChart(focusAnalytics, theme),
            const SizedBox(height: AppSpacing.xl),

            // Activity Heatmap
            _buildSectionTitle('FOCUS ACTIVITY HEATMAP (5 WEEKS)', theme),
            const SizedBox(height: AppSpacing.s),
            _buildActivityHeatmapCard(focusAnalytics, theme),
            const SizedBox(height: AppSpacing.xl),

            // Project Focus Breakdown
            if (focusAnalytics.projectBreakdown.isNotEmpty) ...[
              _buildSectionTitle('PROJECT FOCUS DISTRIBUTION', theme),
              const SizedBox(height: AppSpacing.s),
              _buildProjectDistributionCard(focusAnalytics, theme),
              const SizedBox(height: AppSpacing.xl),
            ],

            // Productivity Insights
            _buildSectionTitle('RULE-BASED PRODUCTIVITY INSIGHTS', theme),
            const SizedBox(height: AppSpacing.s),
            _buildInsightsList(insights, theme),
            const SizedBox(height: AppSpacing.xl),

            // General Task Overview & Charts
            _buildSectionTitle('GENERAL TASK METRICS', theme),
            const SizedBox(height: AppSpacing.s),
            _buildGeneralMetricsGrid(analytics, theme),
            const SizedBox(height: AppSpacing.xl),

            _buildSectionTitle('TASK STATUS BREAKDOWN', theme),
            const SizedBox(height: AppSpacing.s),
            _buildStatusChart(analytics, theme),
            const SizedBox(height: AppSpacing.xl),

            _buildSectionTitle('TASKS BY PRIORITY', theme),
            const SizedBox(height: AppSpacing.s),
            _buildPriorityChart(analytics, theme),
            const SizedBox(height: AppSpacing.xl),

            _buildProjectHealthCard(analytics, theme),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ],
      ),
    ),
  ),
);
}

  Widget _buildFirstUseState(BuildContext context, ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.insights_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            Text(
              'No Productivity Data Yet',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.s),
            Text(
              'Memento calculates authoritative completion rates, daily focus trends, overdue task carryover, and workspace velocity directly from your SQLite database records.\n\nTo populate your analytics dashboard, start by tracking a focus session, creating a project, or adding tasks to your backlog.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Wrap(
              spacing: AppSpacing.m,
              runSpacing: AppSpacing.m,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () => context.push('/focus'),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Start Focus Session'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/tasks'),
                  icon: const Icon(Icons.add_task_rounded),
                  label: const Text('Create a Task'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/projects'),
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('Create a Project'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildFocusMetricsGrid(FocusAnalyticsData data, ThemeData theme) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.m,
      mainAxisSpacing: AppSpacing.m,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Today\'s Focus',
          data.formattedTodayTime,
          Icons.today_rounded,
          theme.colorScheme.primary,
          theme,
        ),
        _buildStatCard(
          'This Week',
          data.formattedWeekTime,
          Icons.date_range_rounded,
          Colors.teal,
          theme,
        ),
        _buildStatCard(
          'This Month',
          data.formattedMonthTime,
          Icons.calendar_month_rounded,
          Colors.indigo,
          theme,
        ),
        _buildStatCard(
          'All-Time Focus',
          data.formattedTotalTime,
          Icons.all_inclusive_rounded,
          Colors.purple,
          theme,
        ),
        _buildStatCard(
          'Current Streak',
          '${data.currentStreakDays} day${data.currentStreakDays == 1 ? '' : 's'}',
          Icons.local_fire_department_rounded,
          Colors.orange.shade800,
          theme,
        ),
        _buildStatCard(
          'Completed Sessions',
          '${data.completedSessionsCount}',
          Icons.check_circle_rounded,
          Colors.green,
          theme,
        ),
      ],
    );
  }

  Widget _buildDailyFocusBarChart(FocusAnalyticsData data, ThemeData theme) {
    if (data.totalFocusSeconds == 0) {
      return const MementoCard(
        padding: EdgeInsets.all(AppSpacing.l),
        child: Center(
          child: Text('No focus sessions recorded yet to display daily trend.'),
        ),
      );
    }

    final daily = data.last7DaysDaily;
    final maxMins = daily.map((d) => d.focusMinutes.toDouble()).reduce((a, b) => a > b ? a : b);
    final maxY = (maxMins + 15).clamp(30.0, 600.0);

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Focus Minutes per Day',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                'Past 7 Days',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.l),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (val, meta) => Text(
                        '${val.toInt()}m',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < daily.length) {
                          return Text(
                            daily[idx].dayLabel,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (val) => FlLine(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                    strokeWidth: 1,
                  ),
                ),
                barGroups: List.generate(daily.length, (i) {
                  final isToday = i == daily.length - 1;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: daily[i].focusMinutes.toDouble(),
                        color: isToday
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.6),
                        width: 18,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityHeatmapCard(FocusAnalyticsData data, ThemeData theme) {
    final cells = data.heatmapCells;
    final selectedCell = _selectedHeatmapCell;

    Color getColorForLevel(int level) {
      switch (level) {
        case 1:
          return theme.colorScheme.primary.withValues(alpha: 0.25);
        case 2:
          return theme.colorScheme.primary.withValues(alpha: 0.50);
        case 3:
          return theme.colorScheme.primary.withValues(alpha: 0.75);
        case 4:
          return theme.colorScheme.primary;
        default:
          return theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
      }
    }

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Focus Consistency Grid',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                '${data.activeDaysCount} active days',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),

          // 35-day grid (7 columns x 5 rows)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemCount: cells.length,
            itemBuilder: (context, index) {
              final cell = cells[index];
              final isSelected = selectedCell?.date == cell.date;

              return InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () {
                  setState(() {
                    _selectedHeatmapCell = cell;
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: getColorForLevel(cell.intensityLevel),
                    borderRadius: BorderRadius.circular(4),
                    border: isSelected
                        ? Border.all(color: theme.colorScheme.onSurface, width: 2)
                        : Border.all(color: Colors.transparent),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.m),

          // Selected inspection or legend
          if (selectedCell != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat.yMMMd().format(selectedCell.date),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  Text(
                    selectedCell.focusMinutes > 0
                        ? '${selectedCell.focusMinutes} min focused'
                        : 'No focus recorded',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: selectedCell.focusMinutes > 0
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tap a tile to inspect',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                Row(
                  children: [
                    Text('Less', style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                    const SizedBox(width: 4),
                    for (int lvl = 0; lvl <= 4; lvl++)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: getColorForLevel(lvl),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    const SizedBox(width: 4),
                    Text('More', style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildProjectDistributionCard(FocusAnalyticsData data, ThemeData theme) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Focus by Workspace',
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSpacing.m),
          ...data.projectBreakdown.map((item) {
            final pct = (item.percentage * 100).toInt();
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.projectName,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      Text(
                        '${item.focusMinutes}m ($pct%)',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.percentage.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsightsList(List<ProductivityInsight> insights, ThemeData theme) {
    if (insights.isEmpty) {
      return const MementoCard(
        padding: EdgeInsets.all(AppSpacing.l),
        child: Center(child: Text('No insights generated yet.')),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: insights.length,
      separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.s),
      itemBuilder: (context, index) {
        final insight = insights[index];

        Color badgeColor;
        IconData icon;
        switch (insight.severity) {
          case InsightSeverity.positive:
            badgeColor = Colors.green;
            icon = Icons.trending_up_rounded;
            break;
          case InsightSeverity.warning:
            badgeColor = Colors.red;
            icon = Icons.warning_amber_rounded;
            break;
          case InsightSeverity.suggestion:
            badgeColor = Colors.blue;
            icon = Icons.lightbulb_outline;
            break;
          default:
            badgeColor = theme.colorScheme.primary;
            icon = Icons.info_outline;
            break;
        }

        return MementoCard(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: badgeColor),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      insight.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      insight.applicablePeriod,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                insight.explanation,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Evidence: ${insight.evidence}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      insight.recommendation,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (insight.suggestedActionRoute != null) ...[
                    const SizedBox(width: AppSpacing.s),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => context.push(insight.suggestedActionRoute!),
                      child: Text(insight.suggestedActionLabel ?? 'View'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGeneralMetricsGrid(AnalyticsData data, ThemeData theme) {
    final ratePercent = (data.taskCompletionRate * 100).toInt();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.m,
      mainAxisSpacing: AppSpacing.m,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard('Total Projects', '${data.totalProjects}', Icons.folder_outlined, theme.colorScheme.primary, theme),
        _buildStatCard('Total Tasks', '${data.totalTasks}', Icons.check_circle_outline, Colors.teal, theme),
        _buildStatCard('Completion Rate', '$ratePercent%', Icons.trending_up, Colors.green, theme),
        _buildStatCard('Overdue Tasks', '${data.overdueTasks}', Icons.warning_amber_rounded, Colors.red, theme),
        _buildStatCard('Knowledge Notes', '${data.totalNotes}', Icons.lightbulb_outline, Colors.amber, theme),
        _buildStatCard('Goals Achieved', '${data.completedGoals}/${data.totalGoals}', Icons.flag_outlined, Colors.purple, theme),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, ThemeData theme) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChart(AnalyticsData data, ThemeData theme) {
    if (data.totalTasks == 0) {
      return const MementoCard(
        padding: EdgeInsets.all(AppSpacing.l),
        child: Center(
          child: Text('No tasks created yet to generate status chart.'),
        ),
      );
    }

    final completed = data.completedTasks.toDouble();
    final pending = data.remainingTasks.toDouble();

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 40,
                sections: [
                  PieChartSectionData(
                    value: completed,
                    title: '${completed.toInt()}',
                    color: Colors.green,
                    radius: 40,
                    titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  PieChartSectionData(
                    value: pending,
                    title: '${pending.toInt()}',
                    color: theme.colorScheme.primary,
                    radius: 40,
                    titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegend(Colors.green, 'Completed (${completed.toInt()})'),
              const SizedBox(width: AppSpacing.l),
              _buildLegend(theme.colorScheme.primary, 'Pending (${pending.toInt()})'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityChart(AnalyticsData data, ThemeData theme) {
    final high = (data.tasksByPriority['high'] ?? 0).toDouble();
    final medium = (data.tasksByPriority['medium'] ?? 0).toDouble();
    final low = (data.tasksByPriority['low'] ?? 0).toDouble();

    if (high == 0 && medium == 0 && low == 0) {
      return const MementoCard(
        padding: EdgeInsets.all(AppSpacing.l),
        child: Center(
          child: Text('No tasks available for priority breakdown.'),
        ),
      );
    }

    final values = [high, medium, low];
    final maxVal = values.reduce((curr, next) => curr > next ? curr : next);
    final maxY = maxVal + 2.0;

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, meta) => Text(val.toInt().toString(), style: const TextStyle(fontSize: 10)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        switch (val.toInt()) {
                          case 0:
                            return const Text('High', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold));
                          case 1:
                            return const Text('Medium', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold));
                          case 2:
                            return const Text('Low', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold));
                          default:
                            return const SizedBox.shrink();
                        }
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: [
                  BarChartGroupData(
                    x: 0,
                    barRods: [
                      BarChartRodData(toY: high, color: Colors.red, width: 22, borderRadius: BorderRadius.circular(4)),
                    ],
                  ),
                  BarChartGroupData(
                    x: 1,
                    barRods: [
                      BarChartRodData(toY: medium, color: Colors.orange, width: 22, borderRadius: BorderRadius.circular(4)),
                    ],
                  ),
                  BarChartGroupData(
                    x: 2,
                    barRods: [
                      BarChartRodData(toY: low, color: Colors.blue, width: 22, borderRadius: BorderRadius.circular(4)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegend(Colors.red, 'High ($high)'),
              const SizedBox(width: AppSpacing.m),
              _buildLegend(Colors.orange, 'Medium ($medium)'),
              const SizedBox(width: AppSpacing.m),
              _buildLegend(Colors.blue, 'Low ($low)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectHealthCard(AnalyticsData data, ThemeData theme) {
    final avgPercent = (data.averageProjectProgress * 100).toInt();

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Average Project Progress',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                '$avgPercent%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: data.averageProjectProgress.clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
