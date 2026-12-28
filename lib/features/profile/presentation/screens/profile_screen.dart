import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/theme/theme_mode_provider.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/notifications/presentation/providers/notification_providers.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:memento/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:memento/core/widgets/memento_button.dart';
import 'package:memento/core/widgets/memento_text_field.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider.notifier).currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleResetTo2027GoalsOnly() async {
    final user = ref.read(authStateProvider.notifier).currentUser;
    if (user == null) return;

    final goals = ref.read(goalsProvider).value ?? [];
    final kept2027Count = goals.where((g) {
      final is2027Deadline = g.deadline != null && g.deadline!.year == 2027;
      return is2027Deadline ||
          g.title.toLowerCase().contains('2027') ||
          (g.description ?? '').toLowerCase().contains('2027');
    }).length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset to 2027 Goals Only?'),
        content: Text(
          'This will permanently delete your projects, tasks, notes, journal entries, '
          'calendar events, focus sessions, and non-2027 goals. '
          '$kept2027Count 2027 goal(s) will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Workspace'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final summary = await DatabaseHelper.purgeTo2027GoalsOnly(user.uid);
    try {
      await ref.read(localNotificationDataSourceProvider).cancelAll();
    } catch (_) {}

    ref.invalidate(projectsProvider);
    ref.invalidate(tasksProvider);
    ref.invalidate(goalsProvider);
    ref.invalidate(notesProvider);
    ref.invalidate(calendarEventsProvider);
    ref.invalidate(analyticsProvider);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Workspace reset complete. Kept ${summary['keptGoals']} 2027 goal(s).',
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    await ref.read(authStateProvider.notifier).signOut();
    if (mounted) {
      context.go('/login');
    }
  }

  Future<void> _saveProfile() async {
    final authNotifier = ref.read(authStateProvider.notifier);
    final user = authNotifier.currentUser;
    if (user == null) return;

    final newName = _nameController.text.trim();
    if (newName.isEmpty) return;

    await authNotifier.updateProfile(newName);

    if (!mounted) return;

    setState(() {
      _isEditing = false;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider.notifier).currentUser;
    final theme = Theme.of(context);

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No user logged in.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () {
              setState(() {
                if (_isEditing) {
                  _nameController.text = user.displayName ?? '';
                }
                _isEditing = !_isEditing;
              });
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: AppSpacing.l),
            CircleAvatar(
              radius: 50,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
              child: user.photoUrl == null
                  ? Icon(Icons.person, size: 50, color: theme.colorScheme.primary)
                  : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            
            if (_isEditing) ...[
              MementoTextField(
                controller: _nameController,
                label: 'Display Name',
              ),
              const SizedBox(height: AppSpacing.l),
              SizedBox(
                width: double.infinity,
                child: MementoButton(
                  onPressed: _saveProfile,
                  label: 'Save Changes',
                ),
              ),
            ] else ...[
              Text(
                user.displayName ?? 'No Name',
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                user.email ?? 'No Email',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),

            ],
            
            const SizedBox(height: AppSpacing.l),
            const Divider(),
            const SizedBox(height: AppSpacing.m),

            // Theme Settings
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'APPEARANCE & THEME',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            Consumer(
              builder: (context, ref, _) {
                final currentMode = ref.watch(themeModeProvider);
                return SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode),
                    ),
                  ],
                  selected: {currentMode},
                  onSelectionChanged: (Set<ThemeMode> newSelection) {
                    ref.read(themeModeProvider.notifier).setThemeMode(newSelection.first);
                  },
                );
              },
            ),

            const SizedBox(height: AppSpacing.l),
            const Divider(),
            const SizedBox(height: AppSpacing.m),

            // Preferences & Alerts
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'PREFERENCES & ALERTS',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            _buildModuleTile(
              context,
              icon: Icons.notifications_active_outlined,
              title: 'Notification Preferences',
              subtitle: 'Push notifications, email alerts, and reminder lead times',
              route: '/settings/notifications',
            ),

            const SizedBox(height: AppSpacing.l),
            const Divider(),
            const SizedBox(height: AppSpacing.m),

            // Workspace Modules Quick Navigation
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'WORKSPACE MODULES',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            _buildModuleTile(
              context,
              icon: Icons.flag_outlined,
              title: 'Goals & Targets',
              subtitle: 'Track measurable milestones and progress',
              route: '/goals',
            ),
            _buildModuleTile(
              context,
              icon: Icons.calendar_month_outlined,
              title: 'Calendar & Schedule',
              subtitle: 'Integrated schedule and task deadlines',
              route: '/calendar',
            ),
            _buildModuleTile(
              context,
              icon: Icons.attach_file_outlined,
              title: 'Documents & Attachments',
              subtitle: 'Local document metadata and file access',
              route: '/documents',
            ),
            _buildModuleTile(
              context,
              icon: Icons.book_outlined,
              title: 'Daily Journal',
              subtitle: 'Mindset reflections and mood tracking',
              route: '/journal',
            ),
            _buildModuleTile(
              context,
              icon: Icons.insights_outlined,
              title: 'Productivity Analytics',
              subtitle: 'Interactive charts and completion rates',
              route: '/analytics',
            ),
            _buildModuleTile(
              context,
              icon: Icons.explore_outlined,
              title: 'Knowledge Explorer',
              subtitle: 'Search and discover your notes, ideas, and insights',
              route: '/explore',
            ),

            const SizedBox(height: AppSpacing.l),
            const Divider(),
            const SizedBox(height: AppSpacing.l),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleResetTo2027GoalsOnly,
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Reset to 2027 Goals Only'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _handleLogout,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text('Log Out', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: theme.colorScheme.primary, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
      onTap: () => context.push(route),
    );
  }
}
