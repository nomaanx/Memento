import 'package:material_ui/material_ui.dart';

class NavigationItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  const NavigationItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
}

const List<NavigationItem> appNavigationItems = [
  NavigationItem(
    label: 'Home',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard_rounded,
    route: '/home',
  ),
  NavigationItem(
    label: '2027',
    icon: Icons.track_changes_outlined,
    activeIcon: Icons.track_changes_rounded,
    route: '/command-center',
  ),
  NavigationItem(
    label: 'Voice AI',
    icon: Icons.mic_none_outlined,
    activeIcon: Icons.mic_rounded,
    route: '/voice-agent',
  ),
  NavigationItem(
    label: 'Routine',
    icon: Icons.schedule_outlined,
    activeIcon: Icons.schedule_rounded,
    route: '/routine',
  ),
  NavigationItem(
    label: 'Focus',
    icon: Icons.timer_outlined,
    activeIcon: Icons.timer_rounded,
    route: '/focus',
  ),
  NavigationItem(
    label: 'Projects',
    icon: Icons.folder_outlined,
    activeIcon: Icons.folder_rounded,
    route: '/projects',
  ),
  NavigationItem(
    label: 'Tasks',
    icon: Icons.check_circle_outline,
    activeIcon: Icons.check_circle_rounded,
    route: '/tasks',
  ),
  NavigationItem(
    label: 'Knowledge',
    icon: Icons.lightbulb_outline,
    activeIcon: Icons.lightbulb_rounded,
    route: '/notes',
  ),
  NavigationItem(
    label: 'Calendar',
    icon: Icons.calendar_month_outlined,
    activeIcon: Icons.calendar_month_rounded,
    route: '/calendar',
  ),
  NavigationItem(
    label: 'Goals',
    icon: Icons.flag_outlined,
    activeIcon: Icons.flag_rounded,
    route: '/goals',
  ),
  NavigationItem(
    label: 'Journal',
    icon: Icons.book_outlined,
    activeIcon: Icons.book_rounded,
    route: '/journal',
  ),
  NavigationItem(
    label: 'Documents',
    icon: Icons.attach_file_outlined,
    activeIcon: Icons.attach_file_rounded,
    route: '/documents',
  ),
  NavigationItem(
    label: 'Analytics',
    icon: Icons.insights_outlined,
    activeIcon: Icons.insights_rounded,
    route: '/analytics',
  ),
  NavigationItem(
    label: 'AI Agent',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome,
    route: '/intelligence',
  ),
  NavigationItem(
    label: 'Explore',
    icon: Icons.explore_outlined,
    activeIcon: Icons.explore_rounded,
    route: '/explore',
  ),
  NavigationItem(
    label: 'Search',
    icon: Icons.search_outlined,
    activeIcon: Icons.search_rounded,
    route: '/search',
  ),
];
