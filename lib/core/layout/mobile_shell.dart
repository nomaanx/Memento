import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class _NavSlot {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String? route;
  final bool isMenu;

  const _NavSlot({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.route,
    this.isMenu = false,
  });
}

const List<_NavSlot> _mobileNavSlots = [
  _NavSlot(
    label: 'Home',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard_rounded,
    route: '/home',
  ),
  _NavSlot(
    label: 'Routine',
    icon: Icons.schedule_outlined,
    activeIcon: Icons.schedule_rounded,
    route: '/routine',
  ),
  _NavSlot(
    label: 'Focus (2h)',
    icon: Icons.timer_outlined,
    activeIcon: Icons.timer_rounded,
    route: '/focus',
  ),
  _NavSlot(
    label: 'Fitness',
    icon: Icons.fitness_center_outlined,
    activeIcon: Icons.fitness_center_rounded,
    route: '/routine',
  ),
  _NavSlot(
    label: 'Menu',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
    isMenu: true,
  ),
];

class MobileShell extends StatelessWidget {
  final Widget child;

  const MobileShell({super.key, required this.child});

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/routine')) return 1;
    if (location.startsWith('/focus')) return 2;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    final slot = _mobileNavSlots[index];
    if (slot.isMenu) {
      _showAllPagesMenu(context);
      return;
    }
    if (slot.route != null) {
      context.go(slot.route!);
    }
  }

  void _showAllPagesMenu(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'All SignalDesk Pages',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      _MenuSection(
                        title: 'Daily Execution',
                        items: const [
                          _MenuLink('Dashboard', Icons.dashboard_outlined, '/home'),
                          _MenuLink('January 2027 (352h)', Icons.bolt_outlined, '/january-2027'),
                          _MenuLink('Routine & Schedule', Icons.schedule_outlined, '/routine'),
                          _MenuLink('Mandatory Focus (2h)', Icons.timer_outlined, '/focus'),
                          _MenuLink('Calendar & Schedule', Icons.calendar_month_outlined, '/calendar'),
                          _MenuLink('Tasks', Icons.check_circle_outline, '/tasks'),
                        ],
                        onTap: (route) {
                          Navigator.of(sheetContext).pop();
                          context.go(route);
                        },
                      ),
                      _MenuSection(
                        title: 'Business & Products',
                        items: const [
                          _MenuLink('SignalFoundry (\$100K)', Icons.track_changes_outlined, '/command-center'),
                          _MenuLink('Commercial Products (Vela · Atlas · Relay · Sentinel)', Icons.work_outline, '/roles'),
                          _MenuLink('Private Systems (SignalOS · SignalDesk)', Icons.hub_outlined, '/signalos'),
                          _MenuLink('Projects', Icons.folder_outlined, '/projects'),
                          _MenuLink('SignalOS Bridge', Icons.sync_alt_outlined, '/signalos/leads'),
                          _MenuLink('Weekly CEO Memo', Icons.summarize_outlined, '/weekly-review'),
                        ],
                        onTap: (route) {
                          Navigator.of(sheetContext).pop();
                          context.go(route);
                        },
                      ),
                      _MenuSection(
                        title: 'Personal & Health',
                        items: const [
                          _MenuLink('Fitness & Diet (Timing/Macros)', Icons.fitness_center_outlined, '/routine'),
                          _MenuLink('Goals', Icons.flag_outlined, '/goals'),
                          _MenuLink('2027 Execution Tracker (20 Criteria)', Icons.verified_outlined, '/achievements-2027'),
                          _MenuLink('Decision Journal', Icons.gavel_outlined, '/decisions'),
                          _MenuLink('Notes & Docs', Icons.lightbulb_outline, '/notes'),
                        ],
                        onTap: (route) {
                          Navigator.of(sheetContext).pop();
                          context.go(route);
                        },
                      ),
                      _MenuSection(
                        title: 'Intelligence & AI',
                        items: const [
                          _MenuLink('Ambrose Voice Agent', Icons.mic_outlined, '/voice-agent'),
                          _MenuLink('Intelligence Hub (Live AI/Funding/GitHub)', Icons.auto_awesome_outlined, '/intelligence'),
                        ],
                        onTap: (route) {
                          Navigator.of(sheetContext).pop();
                          context.go(route);
                        },
                      ),
                      _MenuSection(
                        title: 'System & Discipline',
                        items: const [
                          _MenuLink('Analytics & Reclaimed Hours', Icons.insights_outlined, '/analytics'),
                          _MenuLink('Permissions & Blocker Setup', Icons.security_outlined, '/setup-permissions'),
                          _MenuLink('Notifications & 10s Test', Icons.notifications_outlined, '/settings/notifications'),
                          _MenuLink('Profile & System Health', Icons.person_outline, '/profile'),
                        ],
                        onTap: (route) {
                          Navigator.of(sheetContext).pop();
                          context.go(route);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _calculateSelectedIndex(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: child,
      floatingActionButton: FloatingActionButton(
        heroTag: 'ambrose_fab',
        backgroundColor: const Color(0xFFE85D2A),
        foregroundColor: const Color(0xFFF7F5F0),
        tooltip: 'Ask Ambrose',
        onPressed: () => context.push('/voice-agent'),
        child: const Icon(Icons.mic),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex < _mobileNavSlots.length ? currentIndex : 0,
          onDestinationSelected: (idx) => _onItemTapped(idx, context),
          backgroundColor: theme.colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          destinations: _mobileNavSlots.map((item) {
            return NavigationDestination(
              icon: Icon(item.icon, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              selectedIcon: Icon(
                item.activeIcon,
                color: theme.colorScheme.primary,
              ),
              label: item.label,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _MenuLink {
  final String label;
  final IconData icon;
  final String route;

  const _MenuLink(this.label, this.icon, this.route);
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuLink> items;
  final ValueChanged<String> onTap;

  const _MenuSection({
    required this.title,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: const Color(0xFFE85D2A),
              ),
            ),
          ),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.dividerColor),
            ),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  ListTile(
                    dense: true,
                    leading: Icon(items[i].icon, size: 20),
                    title: Text(items[i].label),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => onTap(items[i].route),
                  ),
                  if (i < items.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
