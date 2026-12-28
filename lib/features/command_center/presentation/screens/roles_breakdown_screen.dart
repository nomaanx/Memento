import 'package:material_ui/material_ui.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';

class RolesBreakdownScreen extends StatefulWidget {
  const RolesBreakdownScreen({super.key});

  @override
  State<RolesBreakdownScreen> createState() => _RolesBreakdownScreenState();
}

class _RolesBreakdownScreenState extends State<RolesBreakdownScreen> {
  static const List<String> _roles = [
    'CEO',
    'Founder',
    'Marketer',
    'Engineer',
    'System Designer',
    'BDE',
  ];

  static const Map<String, List<String>> _responsibilities = {
    'CEO': ['1M Dec 31, 2027 capital allocation', 'Weekly execution review', 'Client contract sign-off'],
    'Founder': ['SignalFoundry positioning', 'Product vision & Vela/SignalOS roadmap', 'Design partner relationships'],
    'Marketer': ['Case studies & technical posts', 'Outbound positioning & messaging', 'Landing page conversion'],
    'Engineer': ['Production Flutter/Python shipping', 'Automated tests & zero-bug releases', 'CI/CD & infra'],
    'System Designer': ['Database schemas & migrations', 'API contracts & security rules', 'Offline-first sync architecture'],
    'BDE': ['Daily prospect discovery', 'Personalized proposal outreach', 'Discovery calls & follow-ups'],
  };

  String _selectedRole = 'CEO';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _responsibilities[_selectedRole] ?? const [];

    return Scaffold(
      appBar: const MementoAppBar(title: 'SignalFoundry Role Breakdown'),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
            child: Row(
              children: _roles.map((r) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s),
                  child: ChoiceChip(
                    label: Text(r),
                    selected: _selectedRole == r,
                    onSelected: (_) => setState(() => _selectedRole = r),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s),
                      child: MementoCard(
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, size: 18),
                            const SizedBox(width: AppSpacing.m),
                            Expanded(child: Text(item, style: theme.textTheme.bodyMedium)),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
