import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

class CommandCenterScreen extends ConsumerStatefulWidget {
  const CommandCenterScreen({super.key});

  @override
  ConsumerState<CommandCenterScreen> createState() => _CommandCenterScreenState();
}

class _CommandCenterScreenState extends ConsumerState<CommandCenterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedQuarter = 1;

  final _weeklyControllers = List.generate(6, (_) => TextEditingController());
  final _quarterNotesController = TextEditingController();
  bool _savingReview = false;

  static const List<String> _categories = [
    'Business (SignalFoundry)',
    'Products (Vela / SignalOS / Memento)',
    'Education (BCA)',
    'Finance',
    'Personal Development',
    'International Expansion',
    'Lifestyle & Vision',
  ];

  static const List<String> _weeklyPrompts = [
    '1. What did I accomplish?',
    '2. Which targets progressed?',
    '3. Which tasks were not completed?',
    '4. What delayed my progress?',
    '5. What should I stop doing?',
    '6. Next week\'s 3 most important outcomes',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final now = DateTime.now();
    _selectedQuarter = ((now.month - 1) ~/ 3) + 1;
    _loadSavedReviews();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in _weeklyControllers) {
      c.dispose();
    }
    _quarterNotesController.dispose();
    super.dispose();
  }

  String get _uid => ref.read(authStateProvider.notifier).currentUser?.uid ?? 'local';

  Future<void> _loadSavedReviews() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final weeklyJson = prefs.getString('weekly_review_$_uid');
      if (weeklyJson != null) {
        final list = (jsonDecode(weeklyJson) as List<dynamic>).cast<String>();
        for (int i = 0; i < _weeklyControllers.length && i < list.length; i++) {
          _weeklyControllers[i].text = list[i];
        }
      }
      final qNotes = prefs.getString('quarter_${_selectedQuarter}_notes_$_uid');
      if (qNotes != null) {
        _quarterNotesController.text = qNotes;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _saveWeeklyReview() async {
    setState(() => _savingReview = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final values = _weeklyControllers.map((c) => c.text.trim()).toList();
      await prefs.setString('weekly_review_$_uid', jsonEncode(values));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weekly review saved.')),
      );
    } finally {
      if (mounted) setState(() => _savingReview = false);
    }
  }

  Future<void> _saveQuarterNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'quarter_${_selectedQuarter}_notes_$_uid',
      _quarterNotesController.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Q$_selectedQuarter review notes saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();
    final goalsState = ref.watch(goalsProvider);
    final tasksState = ref.watch(tasksProvider);

    final now = DateTime.now();
    final endOf2027 = DateTime(2027, 12, 31, 23, 59, 59);
    final daysRemaining2027 = endOf2027.difference(now).inDays.clamp(0, 9999);
    final currentQuarter = ((now.month - 1) ~/ 3) + 1;

    final goals = goalsState.value ?? [];
    final tasks = tasksState.value ?? [];
    final completedGoals = goals.where((g) => g.isCompleted).length;
    final activeGoals = goals.where((g) => !g.isCompleted && g.status != 'cancelled').length;
    final delayedGoals = goals
        .where((g) => !g.isCompleted && g.deadline != null && g.deadline!.isBefore(now))
        .length;
    final overallProgress = goals.isEmpty
        ? 0.0
        : goals.fold<double>(0.0, (sum, g) => sum + g.progressPercentage) / goals.length;

    final overdueTasks = tasks.where((t) => TaskDueDateUtils.isTaskOverdue(t, now: now)).length;
    final pendingTasks = tasks.where((t) => t.status != 'completed' && t.status != 'cancelled').length;

    return Scaffold(
      appBar: MementoAppBar(
        title: '2027 Command Center',
        actions: [
          IconButton(
            icon: const Icon(Icons.mic, color: Color(0xFFE85D2A)),
            tooltip: 'Voice AI',
            onPressed: () => context.push('/voice-agent'),
          ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Manage Goals',
            onPressed: () => context.push('/goals'),
          ),
        ],
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Quarterly'),
              Tab(text: 'Weekly Review'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Overview Tab
                ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    MementoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '2027 Execution Overview',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${DateFormat.yMMMd().format(now)} • Q$currentQuarter • $daysRemaining2027 days left in 2027',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.m),
                          LinearProgressIndicator(
                            value: overallProgress,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: AppSpacing.s),
                          Text(
                            'Overall Goal Progress: ${(overallProgress * 100).toStringAsFixed(0)}%',
                            style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.l),
                    Wrap(
                      spacing: AppSpacing.m,
                      runSpacing: AppSpacing.m,
                      children: [
                        _StatPill(label: 'Total Goals', value: '${goals.length}'),
                        _StatPill(
                          label: 'Completed',
                          value: '$completedGoals',
                          color: semantic?.completed,
                        ),
                        _StatPill(label: 'Active', value: '$activeGoals'),
                        _StatPill(
                          label: 'Delayed',
                          value: '$delayedGoals',
                          color: delayedGoals > 0 ? semantic?.urgent : null,
                        ),
                        _StatPill(label: 'Pending Tasks', value: '$pendingTasks'),
                        _StatPill(
                          label: 'Overdue Tasks',
                          value: '$overdueTasks',
                          color: overdueTasks > 0 ? semantic?.urgent : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '2027 Goal Categories',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        TextButton.icon(
                          onPressed: () => context.push('/goals/create'),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('New Goal'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s),
                    ..._categories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s),
                        child: MementoCard(
                          onTap: () => context.push('/goals'),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cat,
                                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // 2. Quarterly Planning Tab
                ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 1, label: Text('Q1')),
                        ButtonSegment(value: 2, label: Text('Q2')),
                        ButtonSegment(value: 3, label: Text('Q3')),
                        ButtonSegment(value: 4, label: Text('Q4')),
                      ],
                      selected: {_selectedQuarter},
                      onSelectionChanged: (s) async {
                        setState(() => _selectedQuarter = s.first);
                        final prefs = await SharedPreferences.getInstance();
                        _quarterNotesController.text =
                            prefs.getString('quarter_${_selectedQuarter}_notes_$_uid') ?? '';
                      },
                    ),
                    const SizedBox(height: AppSpacing.l),
                    MementoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q$_selectedQuarter Objectives & Review Notes',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: AppSpacing.m),
                          TextField(
                            controller: _quarterNotesController,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              hintText: 'Key objectives, milestones, and quarter review notes...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.m),
                          Align(
                            alignment: Alignment.centerRight,
                            child: ElevatedButton(
                              onPressed: _saveQuarterNotes,
                              child: const Text('Save Quarter Notes'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // 3. Weekly Review Tab
                ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    for (int i = 0; i < _weeklyPrompts.length; i++) ...[
                      Text(
                        _weeklyPrompts[i],
                        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        controller: _weeklyControllers[i],
                        maxLines: 2,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.m),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _savingReview ? null : _saveWeeklyReview,
                        child: Text(_savingReview ? 'Saving...' : 'Save Weekly Review'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _StatPill({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MementoCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}
