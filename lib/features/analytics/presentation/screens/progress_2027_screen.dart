import 'package:material_ui/material_ui.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/planning/domain/annual_2027_plan.dart';

class Progress2027Screen extends StatelessWidget {
  const Progress2027Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final months = Annual2027PlanRepository.buildInitial12Months();
    final jan = months.first;

    return Scaffold(
      appBar: const MementoAppBar(title: '2027 Progress'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          MementoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('January 2027 Capacity',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.s),
                Text(
                    'Planned: ${jan.allocatedHours.toStringAsFixed(0)}h / ${jan.availableCapacityHours.toStringAsFixed(0)}h (${jan.workingDays} working days, ${jan.recoverySundays} recovery Sundays)'),
                const SizedBox(height: AppSpacing.xs),
                Text(
                    'Actual Logged: ${jan.actualHours.toStringAsFixed(1)}h (${jan.completionPercentage.toStringAsFixed(1)}%)'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          ...jan.allocations.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s),
              child: MementoCard(
                child: ListTile(
                  title: Text(a.name),
                  subtitle: Text(a.milestoneFocus),
                  trailing: Text('${a.plannedHours.toStringAsFixed(0)}h'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
