import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/analytics/domain/entities/analytics_data.dart';
import '../providers/analytics_provider.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productivity Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OVERVIEW',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            _buildMetricsGrid(analytics, theme),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'TASK STATUS BREAKDOWN',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            _buildStatusChart(analytics, theme),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'TASKS BY PRIORITY',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            _buildPriorityChart(analytics, theme),
            const SizedBox(height: AppSpacing.xl),
            _buildProjectHealthCard(analytics, theme),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsGrid(AnalyticsData data, ThemeData theme) {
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
