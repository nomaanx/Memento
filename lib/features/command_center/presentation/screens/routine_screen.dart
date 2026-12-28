import 'package:material_ui/material_ui.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/command_center/domain/founder_metrics_utils.dart';

class RoutineScreen extends StatefulWidget {
  const RoutineScreen({super.key});

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  final List<String> _salahBlocks = const ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  int _quranMinutes = 30;
  int _socialCapMinutes = 30;
  final int _socialUsedMinutes = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accounted = _quranMinutes + _socialUsedMinutes + (5 * 20);
    final missing = FounderMetricsUtils.computeMissingTimeMinutes(
      totalCapacityMinutes: 960,
      accountedMinutes: accounted,
    );

    return Scaffold(
      appBar: const MementoAppBar(title: '16h Routine, Salah & Screen Time'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '16-Hour Active Capacity',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Accounted: ${accounted}m • Unaccounted (Missing Time): ${missing}m',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.l),
          Text('Protected Salah Buffers', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: _salahBlocks
                .map((s) => Chip(label: Text('$s (20m buffer)')))
                .toList(),
          ),
          const SizedBox(height: AppSpacing.l),
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quran Recitation Target: $_quranMinutes min/day', style: theme.textTheme.bodyMedium),
                Slider(
                  value: _quranMinutes.toDouble(),
                  min: 10,
                  max: 120,
                  divisions: 11,
                  onChanged: (v) => setState(() => _quranMinutes = v.round()),
                ),
                const Divider(),
                Text(
                  'Social Media Budget: $_socialUsedMinutes / $_socialCapMinutes min',
                  style: theme.textTheme.bodyMedium,
                ),
                Slider(
                  value: _socialCapMinutes.toDouble(),
                  min: 0,
                  max: 120,
                  divisions: 12,
                  onChanged: (v) => setState(() => _socialCapMinutes = v.round()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
