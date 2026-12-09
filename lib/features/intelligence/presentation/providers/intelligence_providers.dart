import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/goals/presentation/providers/goal_provider.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/focus/presentation/providers/focus_providers.dart';
import 'package:memento/features/analytics/presentation/providers/analytics_provider.dart';
import 'package:memento/features/intelligence/domain/entities/goal_plan.dart';
import 'package:memento/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:memento/features/intelligence/domain/services/goal_agent_service.dart';
import 'package:memento/features/intelligence/domain/services/plan_executor_service.dart';

final goalAgentServiceProvider = Provider<GoalAgentService>((ref) {
  return GoalAgentService();
});

final planExecutorServiceProvider = Provider<PlanExecutorService>((ref) {
  return PlanExecutorService(
    goalRepository: ref.watch(goalRepositoryProvider),
    projectRepository: ref.watch(projectRepositoryProvider),
    taskRepository: ref.watch(taskRepositoryProvider),
    noteRepository: ref.watch(noteRepositoryProvider),
    calendarRepository: ref.watch(calendarRepositoryProvider),
  );
});

class IntelligenceMessage {
  final String id;
  final String role; // 'user' or 'agent'
  final String content;
  final GoalPlan? plan;
  final List<String>? clarifyingQuestions;
  final PlanExecutionSummary? executionSummary;
  final DateTime timestamp;

  const IntelligenceMessage({
    required this.id,
    required this.role,
    required this.content,
    this.plan,
    this.clarifyingQuestions,
    this.executionSummary,
    required this.timestamp,
  });

  bool get isUser => role == 'user';
  bool get hasPlan => plan != null;
  bool get hasQuestions => clarifyingQuestions != null && clarifyingQuestions!.isNotEmpty;
  bool get isExecuted => executionSummary != null;
}

class IntelligenceState {
  final List<IntelligenceMessage> messages;
  final bool isThinking;
  final bool isExecuting;
  final double executionProgress;
  final String executionStatusMessage;
  final String? errorMessage;
  final GoalPlan? pendingPlan;

  const IntelligenceState({
    this.messages = const [],
    this.isThinking = false,
    this.isExecuting = false,
    this.executionProgress = 0.0,
    this.executionStatusMessage = '',
    this.errorMessage,
    this.pendingPlan,
  });

  IntelligenceState copyWith({
    List<IntelligenceMessage>? messages,
    bool? isThinking,
    bool? isExecuting,
    double? executionProgress,
    String? executionStatusMessage,
    String? errorMessage,
    bool clearErrorMessage = false,
    GoalPlan? pendingPlan,
    bool clearPendingPlan = false,
  }) {
    return IntelligenceState(
      messages: messages ?? this.messages,
      isThinking: isThinking ?? this.isThinking,
      isExecuting: isExecuting ?? this.isExecuting,
      executionProgress: executionProgress ?? this.executionProgress,
      executionStatusMessage: executionStatusMessage ?? this.executionStatusMessage,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      pendingPlan: clearPendingPlan ? null : (pendingPlan ?? this.pendingPlan),
    );
  }
}

class IntelligenceNotifier extends Notifier<IntelligenceState> {
  @override
  IntelligenceState build() => const IntelligenceState();

  String get _userId {
    final user = ref.read(authStateProvider.notifier).currentUser;
    return user?.uid ?? 'local_user';
  }

  Future<void> submitGoalPrompt(String prompt) async {
    final text = prompt.trim();
    if (text.isEmpty) return;

    final userMessage = IntelligenceMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isThinking: true,
      clearErrorMessage: true,
      clearPendingPlan: true,
    );

    try {
      final agentService = ref.read(goalAgentServiceProvider);
      final projects = ref.read(projectsProvider).value ?? [];
      final goals = ref.read(goalsProvider).value ?? [];
      final tasks = ref.read(tasksProvider).value ?? [];
      final focusStats = ref.read(focusAnalyticsProvider);

      final result = await agentService.processUserGoal(
        prompt: text,
        existingProjects: projects,
        existingGoals: goals,
        existingTasks: tasks,
        existingProjectNames: projects.map((p) => p.name).toList(),
        existingGoalTitles: goals.map((g) => g.title).toList(),
        totalFocusHours: focusStats.totalFocusSeconds ~/ 3600,
      );

      final agentMessage = IntelligenceMessage(
        id: (DateTime.now().microsecondsSinceEpoch + 1).toString(),
        role: 'agent',
        content: result.assistantExplanation,
        plan: result.plan,
        clarifyingQuestions: result.clarifyingQuestions,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, agentMessage],
        isThinking: false,
        pendingPlan: result.plan,
      );
    } catch (e) {
      state = state.copyWith(
        isThinking: false,
        errorMessage: 'Intelligence agent encountered an issue: $e',
      );
    }
  }

  Future<void> approveAndExecutePendingPlan() async {
    final plan = state.pendingPlan;
    if (plan == null) return;

    state = state.copyWith(
      isExecuting: true,
      executionProgress: 0.05,
      executionStatusMessage: 'Initializing SQLite execution...',
    );

    try {
      final executor = ref.read(planExecutorServiceProvider);
      final summary = await executor.executePlan(
        plan: plan,
        userId: _userId,
        onProgress: (msg, frac) {
          state = state.copyWith(
            executionProgress: frac,
            executionStatusMessage: msg,
          );
        },
      );

      // Invalidate all downstream productivity providers to refresh UI immediately
      ref.invalidate(projectsProvider);
      ref.invalidate(tasksProvider);
      ref.invalidate(goalsProvider);
      ref.invalidate(notesProvider);
      ref.invalidate(calendarEventsProvider);
      ref.invalidate(allFocusSessionsProvider);
      ref.invalidate(analyticsProvider);

      final executedAgentMessage = IntelligenceMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        role: 'agent',
        content: 'Plan successfully approved and executed! Created ${summary.totalRecordsCreated} real records in your local productivity database.',
        executionSummary: summary,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        messages: [...state.messages, executedAgentMessage],
        isExecuting: false,
        clearPendingPlan: true,
        executionProgress: 1.0,
        executionStatusMessage: 'Execution complete!',
      );
    } catch (e) {
      state = state.copyWith(
        isExecuting: false,
        errorMessage: 'Failed to execute plan: $e',
      );
    }
  }

  void cancelPendingPlan() {
    state = state.copyWith(
      clearPendingPlan: true,
      executionStatusMessage: 'Plan cancelled by user.',
    );
  }
}

final intelligenceProvider =
    NotifierProvider<IntelligenceNotifier, IntelligenceState>(() {
  return IntelligenceNotifier();
});
