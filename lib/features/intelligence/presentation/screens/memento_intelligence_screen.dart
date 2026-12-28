import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_button.dart';
import 'package:memento/features/intelligence/domain/entities/goal_plan.dart';
import 'package:memento/features/intelligence/domain/services/plan_executor_service.dart';
import 'package:memento/features/intelligence/presentation/providers/intelligence_providers.dart';

class MementoIntelligenceScreen extends ConsumerStatefulWidget {
  const MementoIntelligenceScreen({super.key});

  @override
  ConsumerState<MementoIntelligenceScreen> createState() =>
      _MementoIntelligenceScreenState();
}

class _MementoIntelligenceScreenState
    extends ConsumerState<MementoIntelligenceScreen> {
  final TextEditingController _promptController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<String> _examplePrompts = [
    'I want to become an AI engineer in 12 months. I can study two hours daily. Create my roadmap, monthly milestones, weekly projects, daily tasks, priorities and deadlines.',
    'Build & ship a cross-platform Flutter application in 60 days, studying 1 hour daily.',
    'Master algorithms, system design, and coding interviews in 90 days.',
    'Review my current backlog progress and suggest roadmap replanning.',
  ];

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitPrompt(String prompt) {
    if (prompt.trim().isEmpty) return;
    _promptController.clear();
    ref.read(intelligenceProvider.notifier).submitGoalPrompt(prompt);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(intelligenceProvider);
    final theme = Theme.of(context);

    ref.listen(intelligenceProvider, (prev, next) {
      if (prev?.messages.length != next.messages.length ||
          prev?.isThinking != next.isThinking ||
          prev?.isExecuting != next.isExecuting) {
        _scrollToBottom();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_awesome, size: 18, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: AppSpacing.s),
            const Text('Memento Intelligence'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: state.messages.isEmpty
                ? _buildWelcomeHero(theme)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.l),
                    itemCount: state.messages.length + (state.isThinking ? 1 : 0) + (state.isExecuting ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < state.messages.length) {
                        final msg = state.messages[index];
                        return _buildMessageItem(msg, theme);
                      }

                      if (state.isThinking && index == state.messages.length) {
                        return _buildThinkingCard(theme);
                      }

                      if (state.isExecuting) {
                        return _buildExecutingCard(state, theme);
                      }

                      return const SizedBox.shrink();
                    },
                  ),
          ),
          if (state.pendingPlan != null && !state.isExecuting)
            _buildApprovalBar(state.pendingPlan!, theme),
          if (state.errorMessage != null)
            _buildErrorBanner(state.errorMessage!, theme),
          _buildInputBar(state, theme),
        ],
      ),
    );
  }

  Widget _buildWelcomeHero(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MementoCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.psychology_rounded,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Goal-to-Execution Agent',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Powered by Gemini & Local SQLite',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.l),
                Text(
                  'Transform any long-term goal into an executable roadmap with milestones, workspaces, weekly tasks, and study notes.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  '1. State your goal and daily time commitment.\n2. Preview the AI-structured execution plan.\n3. Approve to create real SQLite records in Memento.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'EXAMPLE PROMPTS',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          ..._examplePrompts.map((prompt) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _submitPrompt(prompt),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.m),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.s),
                        Expanded(
                          child: Text(
                            prompt,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildMessageItem(IntelligenceMessage msg, ThemeData theme) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.m, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.m),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(16).copyWith(
              bottomRight: const Radius.circular(0),
            ),
          ),
          child: Text(
            msg.content,
            style: TextStyle(
              color: theme.colorScheme.onPrimary,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    // Agent response
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(Icons.auto_awesome, size: 14, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: AppSpacing.s),
              Text(
                'Memento Intelligence',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Text(
                DateFormat('h:mm a').format(msg.timestamp),
                style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Container(
            padding: const EdgeInsets.all(AppSpacing.l),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  msg.content,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                if (msg.hasQuestions) ...[
                  const SizedBox(height: AppSpacing.m),
                  const Divider(),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    'Clarifying Details Needed:',
                    style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: 12),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...msg.clarifyingQuestions!.map((q) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                            Expanded(child: Text(q, style: const TextStyle(fontSize: 12))),
                          ],
                        ),
                      )),
                ],
                if (msg.hasPlan) ...[
                  const SizedBox(height: AppSpacing.l),
                  _buildPlanPreviewCard(msg.plan!, theme),
                ],
                if (msg.isExecuted) ...[
                  const SizedBox(height: AppSpacing.l),
                  _buildExecutionSummaryCard(msg.executionSummary!, theme),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanPreviewCard(GoalPlan plan, ThemeData theme) {
    final dateFormat = DateFormat('MMM d, yyyy');

    return MementoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  plan.roadmapTitle,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${plan.durationMonths} Mos • ${plan.dailyCommitmentMinutes}m/day',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Text(plan.summary, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.m),
          const Divider(),
          const SizedBox(height: AppSpacing.s),

          // Plan Items Counts
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPlanBadge('Goals', '${plan.goals.length}', Icons.flag_outlined, Colors.purple, theme),
              _buildPlanBadge('Projects', '${plan.projects.length}', Icons.folder_outlined, theme.colorScheme.primary, theme),
              _buildPlanBadge('Tasks', '${plan.tasks.length}', Icons.check_circle_outline, Colors.teal, theme),
              _buildPlanBadge('Notes', '${plan.notes.length}', Icons.menu_book_outlined, Colors.amber.shade800, theme),
              if (plan.events.isNotEmpty)
                _buildPlanBadge('Events', '${plan.events.length}', Icons.calendar_today_outlined, Colors.indigo, theme),
            ],
          ),
          const SizedBox(height: AppSpacing.l),

          // Project breakdown preview
          Text(
            'WORKSPACES & PROJECTS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary, letterSpacing: 1),
          ),
          const SizedBox(height: AppSpacing.s),
          ...plan.projects.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.folder_open_rounded, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    Text(
                      'Due ${dateFormat.format(p.deadline)}',
                      style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: AppSpacing.m),

          // Sample tasks preview
          Text(
            'SAMPLE TASKS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary, letterSpacing: 1),
          ),
          const SizedBox(height: AppSpacing.s),
          ...plan.tasks.take(4).map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(Icons.check_box_outline_blank_rounded, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(t.title, style: const TextStyle(fontSize: 12)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: t.priority == 'high' ? Colors.red.withValues(alpha: 0.15) : Colors.blue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        t.priority.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: t.priority == 'high' ? Colors.red : Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildPlanBadge(String label, String count, IconData icon, Color color, ThemeData theme) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 2),
        Text(count, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label, style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _buildApprovalBar(GoalPlan plan, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.m),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => ref.read(intelligenceProvider.notifier).cancelPendingPlan(),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: () => ref.read(intelligenceProvider.notifier).approveAndExecutePendingPlan(),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Approve & Create'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThinkingCard(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.m),
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.m),
          Text(
            'Analyzing goal constraints & generating roadmap...',
            style: TextStyle(fontSize: 13, color: theme.colorScheme.primary, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutingCard(IntelligenceState state, ThemeData theme) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.s),
              Text(
                'Writing to SQLite Productivity Database...',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          LinearProgressIndicator(value: state.executionProgress),
          const SizedBox(height: AppSpacing.s),
          Text(
            state.executionStatusMessage,
            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutionSummaryCard(PlanExecutionSummary summary, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
              const SizedBox(width: AppSpacing.s),
              Text(
                '${summary.totalRecordsCreated} Records Created in SQLite',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            '• ${summary.goalsCreated} Goals configured\n'
            '• ${summary.projectsCreated} Projects established\n'
            '• ${summary.tasksCreated} Tasks scheduled\n'
            '• ${summary.notesCreated} Reference study notes pinned\n'
            '${summary.eventsCreated > 0 ? '• ${summary.eventsCreated} Study & review events scheduled\n' : ''}'
            '${summary.itemsSkippedAsDuplicate > 0 ? '• ${summary.itemsSkippedAsDuplicate} duplicate records preserved\n' : ''}'
            '• Verified in local SQLite storage: ${summary.verifiedInStorage ? 'YES' : 'PENDING'}',
            style: const TextStyle(fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: AppSpacing.m),
          Row(
            children: [
              Expanded(
                child: MementoButton(
                  label: 'Projects',
                  icon: Icons.folder_outlined,
                  onPressed: () => context.push('/projects'),
                  type: ButtonType.secondary,
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: MementoButton(
                  label: 'Tasks',
                  icon: Icons.checklist_rounded,
                  onPressed: () => context.push('/tasks'),
                  type: ButtonType.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
      color: theme.colorScheme.errorContainer,
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(IntelligenceState state, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _promptController,
              enabled: !state.isThinking && !state.isExecuting,
              textInputAction: TextInputAction.send,
              onSubmitted: _submitPrompt,
              maxLines: null,
              decoration: InputDecoration(
                hintText: 'Enter your goal and schedule constraints...',
                isDense: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          IconButton.filled(
            onPressed: state.isThinking || state.isExecuting
                ? null
                : () => _submitPrompt(_promptController.text),
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
