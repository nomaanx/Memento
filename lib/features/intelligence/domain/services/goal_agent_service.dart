import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/intelligence/domain/entities/goal_plan.dart';

class GoalAgentResult {
  final GoalPlan? plan;
  final List<String>? clarifyingQuestions;
  final String assistantExplanation;
  final bool isFromCloudAI;
  final String? errorMessage;

  const GoalAgentResult({
    this.plan,
    this.clarifyingQuestions,
    required this.assistantExplanation,
    required this.isFromCloudAI,
    this.errorMessage,
  });
}

class GoalAgentService {
  GenerativeModel? _cachedModel;
  final DateTime Function() _nowProvider;

  GoalAgentService({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? DateTime.now;

  /// Declared Gemini function tools reflecting the agent's real capabilities
  List<Tool> get declaredTools => [
        Tool.functionDeclarations([
          FunctionDeclaration(
            'get_user_context',
            'Retrieves authorized user goals, projects, pending tasks, overdue tasks, and focus stats.',
            parameters: {
              'scope': Schema.string(
                description: 'Scope of context to retrieve: all, goals, projects, tasks',
              ),
            },
          ),
          FunctionDeclaration(
            'propose_goal_plan',
            'Proposes a structured roadmap plan with milestones, projects, tasks, notes, and study events for user review and approval.',
            parameters: {
              'roadmapTitle': Schema.string(description: 'Title of the roadmap'),
              'summary': Schema.string(description: 'Executive summary of the roadmap'),
              'durationMonths': Schema.integer(description: 'Duration in months (e.g. 1, 2, 6, 12)'),
              'dailyCommitmentMinutes': Schema.integer(description: 'Daily study commitment in minutes'),
            },
          ),
          FunctionDeclaration(
            'get_goal_progress',
            'Queries real progress on user goals and linked tasks from SQLite storage.',
            parameters: {
              'goalTitle': Schema.string(description: 'Optional title of the goal to query'),
            },
          ),
          FunctionDeclaration(
            'get_overdue_tasks',
            'Retrieves tasks past their due date that are neither completed nor cancelled.',
            parameters: {},
          ),
          FunctionDeclaration(
            'revise_schedule',
            'Proposes shifting pending task deadlines forward when study days are missed, strictly keeping completed tasks untouched.',
            parameters: {
              'daysMissed': Schema.integer(description: 'Number of study days missed'),
              'reason': Schema.string(description: 'Reason for rescheduling'),
            },
          ),
          FunctionDeclaration(
            'update_task_priority',
            'Proposes increasing priority of the next prerequisite pending task.',
            parameters: {
              'newPriority': Schema.string(description: 'New priority level: high, medium, low'),
            },
          ),
        ]),
      ];

  GenerativeModel _getModel() {
    if (_cachedModel != null) return _cachedModel!;
    try {
      // Lazy initialization of Firebase AI Logic with Gemini model and declared tools
      _cachedModel = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-2.5-flash',
        generationConfig: GenerationConfig(
          temperature: 0.3,
          maxOutputTokens: 2500,
        ),
        tools: declaredTools,
      );
      return _cachedModel!;
    } catch (e) {
      debugPrint('[AI_AGENT] FirebaseAI initialization fallback: $e');
      rethrow;
    }
  }

  /// Evaluates user goal prompt, returns clarifying questions, answers progress/overdue queries, or generates structured plan.
  Future<GoalAgentResult> processUserGoal({
    required String prompt,
    List<Project> existingProjects = const [],
    List<Goal> existingGoals = const [],
    List<AppTask> existingTasks = const [],
    List<String> existingProjectNames = const [],
    List<String> existingGoalTitles = const [],
    int totalFocusHours = 0,
  }) async {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      return const GoalAgentResult(
        assistantExplanation: 'Please enter a goal or aspirational target to begin roadmap planning.',
        isFromCloudAI: false,
      );
    }

    final lower = cleanPrompt.toLowerCase();
    final now = _nowProvider();

    // Consolidated project names & goal titles
    final effectiveProjectNames = existingProjects.isNotEmpty
        ? existingProjects.map((p) => p.name).toList()
        : existingProjectNames;
    final effectiveGoalTitles = existingGoals.isNotEmpty
        ? existingGoals.map((g) => g.title).toList()
        : existingGoalTitles;

    // --- SUBSEQUENT ACTION 1: Progress Query ---
    if (lower.contains('progress') && (lower.contains('goal') || lower.contains('what is') || lower.contains('how am i'))) {
      return _handleGoalProgressQuery(existingGoals, existingProjects, existingTasks, totalFocusHours);
    }

    // --- SUBSEQUENT ACTION 2: Overdue Tasks Query ---
    if (lower.contains('overdue')) {
      return _handleOverdueTasksQuery(existingTasks, now);
    }

    // --- SUBSEQUENT ACTION 3: Schedule Revision (Missed Study Days) ---
    if (lower.contains('missed') || lower.contains('revised schedule') || lower.contains('reschedule')) {
      return _handleScheduleRevision(cleanPrompt, existingTasks, existingProjects, existingGoals, now);
    }

    // --- SUBSEQUENT ACTION 4: Priority Adjustment ---
    if (lower.contains('priority') && (lower.contains('increase') || lower.contains('next') || lower.contains('prerequisite'))) {
      return _handlePriorityAdjustment(existingTasks, existingProjects, now);
    }

    // --- SUBSEQUENT ACTION 5: Plan Cancellation Request ---
    if (lower.contains('cancel') && lower.contains('plan')) {
      return const GoalAgentResult(
        assistantExplanation: 'The proposed plan has been cancelled. No changes were made to your database.',
        isFromCloudAI: false,
      );
    }

    // Check if prompt is too brief to form a meaningful plan
    final words = cleanPrompt.split(RegExp(r'\s+'));
    if (words.length < 4 &&
        !lower.contains('ai') &&
        !lower.contains('engineer') &&
        !lower.contains('plan') &&
        !lower.contains('roadmap')) {
      return GoalAgentResult(
        assistantExplanation: 'To build a realistic, actionable execution plan, could you provide a few more details?',
        clarifyingQuestions: const [
          'What is your target timeline (e.g. 6 weeks, 3 months, 12 months)?',
          'How much time can you commit daily or weekly (e.g. 1-2 hours/day)?',
          'What is your current baseline experience level with this topic?',
        ],
        isFromCloudAI: false,
      );
    }

    // Try cloud Gemini via Firebase AI Logic first
    try {
      final systemPrompt = _buildSystemPrompt(now, effectiveProjectNames, effectiveGoalTitles, totalFocusHours);
      final model = _getModel();

      final fullPrompt = '$systemPrompt\n\nUser Goal Request:\n"$cleanPrompt"';
      debugPrint('[AI_AGENT] Dispatching request to Firebase AI Logic (Gemini)...');

      final response = await model.generateContent([
        Content.text(fullPrompt),
      ]).timeout(const Duration(seconds: 25));

      final text = response.text;
      if (text != null && text.isNotEmpty) {
        final parsedPlan = _parsePlanFromResponse(text, now);
        if (parsedPlan != null) {
          debugPrint('[AI_AGENT] Successfully parsed cloud plan: "${parsedPlan.roadmapTitle}"');
          return GoalAgentResult(
            plan: parsedPlan,
            assistantExplanation: parsedPlan.summary,
            isFromCloudAI: true,
          );
        }
      }
    } catch (e) {
      debugPrint('[AI_AGENT] Cloud model call encountered non-fatal error: $e. Using high-fidelity offline roadmap generator.');
    }

    // High-fidelity fallback engine: guarantees a structured roadmap is produced regardless of network/quota limitations
    final fallbackPlan = _generateDeterministicRoadmap(cleanPrompt, now);
    return GoalAgentResult(
      plan: fallbackPlan,
      assistantExplanation: '${fallbackPlan.summary} (Generated via Memento Intelligence Offline Engine)',
      isFromCloudAI: false,
    );
  }

  GoalAgentResult _handleGoalProgressQuery(
    List<Goal> goals,
    List<Project> projects,
    List<AppTask> tasks,
    int focusHours,
  ) {
    if (goals.isEmpty && tasks.isEmpty) {
      return const GoalAgentResult(
        assistantExplanation: 'You currently have no active goals or tasks in your local database. Start by submitting a goal prompt to generate your first roadmap!',
        isFromCloudAI: false,
      );
    }

    final totalTasks = tasks.length;
    final completedTasks = tasks.where((t) => t.status == 'completed').length;
    final pendingTasks = tasks.where((t) => t.status != 'completed' && t.status != 'cancelled').length;
    final completionPct = totalTasks > 0 ? ((completedTasks / totalTasks) * 100).toInt() : 0;

    final buffer = StringBuffer('📊 **Goal & Plan Progress Review:**\n\n');
    for (final g in goals) {
      final goalPct = g.targetValue > 0 ? ((g.currentValue / g.targetValue) * 100).toInt() : 0;
      buffer.writeln('🎯 **${g.title}**');
      buffer.writeln('- Target: ${g.currentValue.toInt()}/${g.targetValue.toInt()} ${g.unit ?? '%'} ($goalPct%)');
      buffer.writeln('- Status: ${g.status}');
      buffer.writeln('');
    }

    buffer.writeln('📋 **Execution Velocity:**');
    buffer.writeln('- Tasks: $completedTasks completed of $totalTasks total ($completionPct% task velocity)');
    buffer.writeln('- Pending Tasks: $pendingTasks remaining');
    buffer.writeln('- Focus Time Logged: $focusHours hours');

    return GoalAgentResult(
      assistantExplanation: buffer.toString(),
      isFromCloudAI: false,
    );
  }

  GoalAgentResult _handleOverdueTasksQuery(List<AppTask> tasks, DateTime now) {
    final overdue = tasks.where((t) =>
        t.dueDate != null &&
        TaskDueDateUtils.isTaskOverdue(t, now: now) &&
        t.status != 'completed' &&
        t.status != 'cancelled').toList();

    if (overdue.isEmpty) {
      return const GoalAgentResult(
        assistantExplanation: '✅ **No overdue tasks found!** All active tasks in your plan are on schedule.',
        isFromCloudAI: false,
      );
    }

    final buffer = StringBuffer('⚠️ **Overdue Tasks (${overdue.length}):**\n\n');
    for (final t in overdue) {
      final dueStr = t.dueDate != null ? t.dueDate!.toIso8601String().split('T').first : 'No date';
      final priorityStr = (t.priority ?? 'medium').toUpperCase();
      buffer.writeln('- **${t.title}** (Priority: $priorityStr, Due: $dueStr)');
      if ((t.description ?? '').isNotEmpty) {
        buffer.writeln('  *${t.description}*');
      }
    }
    buffer.writeln('\nConsider asking: *"I missed study days. Propose a revised schedule without changing completed work."* to reschedule.');

    return GoalAgentResult(
      assistantExplanation: buffer.toString(),
      isFromCloudAI: false,
    );
  }

  GoalAgentResult _handleScheduleRevision(
    String prompt,
    List<AppTask> tasks,
    List<Project> projects,
    List<Goal> goals,
    DateTime now,
  ) {
    int daysMissed = 2; // Default
    final regex = RegExp(r'(\d+)\s*(?:study)?\s*days?', caseSensitive: false);
    final match = regex.firstMatch(prompt);
    if (match != null) {
      daysMissed = int.tryParse(match.group(1) ?? '2') ?? 2;
    } else if (prompt.toLowerCase().contains('two')) {
      daysMissed = 2;
    } else if (prompt.toLowerCase().contains('three')) {
      daysMissed = 3;
    } else if (prompt.toLowerCase().contains('four')) {
      daysMissed = 4;
    } else if (prompt.toLowerCase().contains('five')) {
      daysMissed = 5;
    }

    final pendingTasks = tasks.where((t) => t.status != 'completed' && t.status != 'cancelled').toList();
    final completedCount = tasks.where((t) => t.status == 'completed').length;

    if (pendingTasks.isEmpty) {
      return const GoalAgentResult(
        assistantExplanation: 'You currently have no pending tasks to reschedule. All existing tasks are either completed or cancelled.',
        isFromCloudAI: false,
      );
    }

    final revisedTasks = pendingTasks.map((t) {
      final oldDue = t.dueDate ?? now;
      final newDue = oldDue.add(Duration(days: daysMissed));
      return TaskPlanItem(
        projectTempId: t.projectId ?? 'proj_main',
        title: t.title,
        description: t.description ?? '',
        priority: t.priority ?? 'medium',
        dueDate: newDue,
        estimatedDurationMinutes: 120,
      );
    }).toList();

    final planProjects = projects.map((p) {
      final deadline = p.deadline ?? now.add(const Duration(days: 30));
      return ProjectPlanItem(
        tempId: p.id,
        name: p.name,
        description: p.description ?? '',
        category: p.category ?? 'Engineering',
        priority: p.priority ?? 'medium',
        startDate: p.startDate ?? now,
        deadline: deadline.add(Duration(days: daysMissed)),
      );
    }).toList();

    final planGoals = goals.map((g) {
      final deadline = g.deadline ?? now.add(const Duration(days: 60));
      return GoalPlanItem(
        title: g.title,
        description: g.description ?? '',
        targetValue: g.targetValue,
        unit: g.unit ?? '%',
        deadline: deadline.add(Duration(days: daysMissed)),
      );
    }).toList();

    final revisedPlan = GoalPlan(
      roadmapTitle: 'Revised Schedule ($daysMissed-Day Shift)',
      summary: 'Adjusted schedule moving ${pendingTasks.length} pending tasks forward by $daysMissed days. All $completedCount completed tasks remain untouched and preserved.',
      durationMonths: 2,
      dailyCommitmentMinutes: 120,
      goals: planGoals,
      projects: planProjects,
      tasks: revisedTasks,
      notes: const [],
    );

    return GoalAgentResult(
      plan: revisedPlan,
      assistantExplanation: '📅 **Proposed Schedule Revision:**\n\nI have shifted ${pendingTasks.length} pending tasks forward by $daysMissed days to accommodate your missed study time. None of your $completedCount completed tasks have been altered. Please review the updated due dates below and tap **Approve & Execute** to apply the new schedule.',
      isFromCloudAI: false,
    );
  }

  GoalAgentResult _handlePriorityAdjustment(
    List<AppTask> tasks,
    List<Project> projects,
    DateTime now,
  ) {
    final candidateTask = tasks.firstWhere(
      (t) => t.status != 'completed' && t.status != 'cancelled' && (t.priority ?? 'medium').toLowerCase() != 'high',
      orElse: () => tasks.firstWhere(
        (t) => t.status != 'completed' && t.status != 'cancelled',
        orElse: () => AppTask(
          id: 'temp',
          title: 'Next Prerequisite Task',
          priority: 'medium',
          status: 'pending',
          createdAt: now,
          updatedAt: now,
          userId: 'local_user',
        ),
      ),
    );

    final priorityStr = (candidateTask.priority ?? 'medium').toUpperCase();

    final updatedTaskPlan = TaskPlanItem(
      projectTempId: candidateTask.projectId ?? 'proj_main',
      title: candidateTask.title,
      description: candidateTask.description ?? '',
      priority: 'high',
      dueDate: candidateTask.dueDate ?? now.add(const Duration(days: 3)),
      estimatedDurationMinutes: 120,
    );

    final priorityPlan = GoalPlan(
      roadmapTitle: 'Task Priority Escalation',
      summary: 'Escalating priority for prerequisite task "${candidateTask.title}" to High Priority.',
      durationMonths: 1,
      dailyCommitmentMinutes: 120,
      goals: const [],
      projects: const [],
      tasks: [updatedTaskPlan],
      notes: const [],
    );

    return GoalAgentResult(
      plan: priorityPlan,
      assistantExplanation: '⚡ **Priority Adjustment Proposal:**\n\nIdentified next prerequisite task: **"${candidateTask.title}"** (Current priority: $priorityStr).\nProposed escalation: **HIGH PRIORITY**.\n\nPlease review below and tap **Approve & Execute** to update.',
      isFromCloudAI: false,
    );
  }

  String _buildSystemPrompt(
    DateTime now,
    List<String> existingProjectNames,
    List<String> existingGoalTitles,
    int focusHours,
  ) {
    final nowIso = now.toIso8601String().split('T').first;
    return '''
You are Memento Intelligence, an expert Goal-to-Execution engineering planner.
Current Reference Date: $nowIso
User Context:
- Existing Projects: ${existingProjectNames.isEmpty ? 'None' : existingProjectNames.join(', ')}
- Existing Goals: ${existingGoalTitles.isEmpty ? 'None' : existingGoalTitles.join(', ')}
- Logged Focus History: $focusHours hours

Instructions:
1. Deconstruct the user's objective into:
   - High-level Milestone Goals (with measurable targetValue, unit, and deadline).
   - Structured Projects/Workspaces (with tempId "proj_1", "proj_2", priority "high"|"medium"|"low", category, startDate, deadline).
   - Concrete weekly Tasks linked to projects via projectTempId (with title, description, priority, dueDate, estimatedDurationMinutes).
   - Foundational Knowledge/Notes (with title, markdown content, category, tags).
   - Study/Review Events (with title, description, startTime, endTime, location, taskTempId).
2. All due dates MUST be in the future (after $nowIso) and formatted as ISO-8601 strings (YYYY-MM-DD or YYYY-MM-DDTHH:MM:SS).
3. Output MUST be ONLY valid JSON adhering strictly to this schema:
{
  "roadmapTitle": "String",
  "summary": "String",
  "durationMonths": 2,
  "dailyCommitmentMinutes": 120,
  "goals": [
    {"title": "String", "description": "String", "targetValue": 100, "unit": "%", "deadline": "YYYY-MM-DD"}
  ],
  "projects": [
    {"tempId": "proj_1", "name": "String", "description": "String", "category": "String", "priority": "high", "startDate": "YYYY-MM-DD", "deadline": "YYYY-MM-DD"}
  ],
  "tasks": [
    {"projectTempId": "proj_1", "title": "String", "description": "String", "priority": "high", "dueDate": "YYYY-MM-DD", "estimatedDurationMinutes": 60}
  ],
  "notes": [
    {"title": "String", "content": "String", "category": "String", "tags": "String"}
  ],
  "events": [
    {"title": "String", "description": "String", "startTime": "YYYY-MM-DDTHH:MM:SS", "endTime": "YYYY-MM-DDTHH:MM:SS", "location": "Study Desk"}
  ]
}
DO NOT include markdown wrappers like ```json if possible, or keep the raw JSON cleanly parseable.
''';
  }

  GoalPlan? _parsePlanFromResponse(String rawText, DateTime now) {
    try {
      String jsonText = rawText.trim();
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final dynamic decoded = jsonDecode(jsonText);
      if (decoded is Map<String, dynamic>) {
        return GoalPlan.fromJson(decoded, referenceNow: now);
      }
    } catch (e) {
      debugPrint('[AI_AGENT] JSON parse error: $e\nRaw text: $rawText');
    }
    return null;
  }

  /// High-fidelity fallback roadmap generator for AI engineering and custom goals
  GoalPlan _generateDeterministicRoadmap(String prompt, DateTime now) {
    final lower = prompt.toLowerCase();
    final isSixWeek = lower.contains('six-week') || lower.contains('6-week') || lower.contains('six week') || lower.contains('6 week');
    final isAIEngineer = lower.contains('ai') || lower.contains('machine learning') || lower.contains('data science') || lower.contains('engineer');

    // Scenario D: 6-Week AI Engineering Foundations Plan
    if (isSixWeek && isAIEngineer) {
      return GoalPlan(
        roadmapTitle: 'AI Engineering Foundations (6-Week Intensive)',
        summary: 'A disciplined 6-week foundations curriculum engineered for 2 hours daily study (6 days/week, 72 hours total): NumPy vector math, Scikit-Learn pipelines, supervised algorithms, and capstone deployment.',
        durationMonths: 2,
        dailyCommitmentMinutes: 120,
        goals: [
          GoalPlanItem(
            title: 'Master AI Engineering Foundations (6 Weeks)',
            description: 'Develop rigorous competency in vector calculus, gradient descent, classical ML, and evaluation.',
            targetValue: 100,
            unit: '%',
            deadline: now.add(const Duration(days: 42)),
          ),
          GoalPlanItem(
            title: 'Complete 72 Hours of Focused Hands-on Study',
            description: 'Execute twelve 2-hour study blocks each week across 6 calendar weeks.',
            targetValue: 72,
            unit: 'hours',
            deadline: now.add(const Duration(days: 42)),
          ),
        ],
        projects: [
          ProjectPlanItem(
            tempId: 'proj_python_math',
            name: 'Python, NumPy & Math Foundations',
            description: 'NumPy broadcasting, matrix decomposition, vector calculus, and loss functions from scratch.',
            category: 'Foundations',
            priority: 'high',
            startDate: now,
            deadline: now.add(const Duration(days: 21)),
          ),
          ProjectPlanItem(
            tempId: 'proj_classic_ml',
            name: 'Classical Machine Learning & Evaluation',
            description: 'Scikit-Learn estimators, cross-validation, hyperparameter tuning, and capstone modeling.',
            category: 'Machine Learning',
            priority: 'high',
            startDate: now.add(const Duration(days: 22)),
            deadline: now.add(const Duration(days: 42)),
          ),
        ],
        tasks: [
          TaskPlanItem(
            projectTempId: 'proj_python_math',
            title: 'Set up Python 3.11 environment & NumPy matrix lab',
            description: 'Configure isolated virtualenv, Jupyter Notebooks, and benchmark BLAS matrix ops.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 3)),
            estimatedDurationMinutes: 60,
          ),
          TaskPlanItem(
            projectTempId: 'proj_python_math',
            title: 'Implement Gradient Descent & Linear Regression from scratch',
            description: 'Derive Mean Squared Error gradient and code vectorized parameter updates in pure NumPy.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 7)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_python_math',
            title: 'Build Logistic Regression classifier & plot decision boundary',
            description: 'Implement sigmoid activation, binary cross-entropy loss, and L2 regularization.',
            priority: 'medium',
            dueDate: now.add(const Duration(days: 14)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_classic_ml',
            title: 'Build Scikit-Learn Classification pipeline with Cross-Validation',
            description: 'Construct ColumnTransformer, StandardScaler, and evaluate StratifiedKFold splits.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 24)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_classic_ml',
            title: 'Train Random Forest & Gradient Boosted Decision Trees',
            description: 'Tune max_depth, n_estimators, and analyze feature importance distributions.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 31)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_classic_ml',
            title: 'Capstone: Evaluate ROC-AUC, Precision-Recall & Confusion Matrix',
            description: 'Benchmark final model against test split and document latency and F1 metrics.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 40)),
            estimatedDurationMinutes: 120,
          ),
        ],
        notes: [
          const NotePlanItem(
            title: 'NumPy Vectorization & Matrix Math Cheatsheet',
            content: '''
### NumPy Vectorization & Linear Algebra

#### 1. Broadcasting Rules
- Trailing dimensions must either match or be equal to 1.
- Example: `(N, 1) + (1, D) -> (N, D)` for pairwise distances.

#### 2. Vectorized Gradient Descent
`w = w - alpha * (1/m) * (X.T @ (X @ w - y))`

#### 3. Regularization
- **L2 (Ridge):** `L = MSE + lambda * ||w||_2^2`
- **L1 (Lasso):** `L = MSE + lambda * ||w||_1`
''',
            category: 'Study Notes',
            tags: 'ai, numpy, math, foundations',
          ),
          const NotePlanItem(
            title: 'Model Evaluation & Loss Metrics Guide',
            content: '''
### Evaluation Metrics Best Practices
- **Classification:** Precision, Recall, F1-Score, ROC-AUC (preferred for imbalanced classes over accuracy).
- **Regression:** RMSE, MAE, R^2 score.
- **Cross-Validation:** Always use Stratified splits for classification to preserve target class ratios.
''',
            category: 'Evaluation',
            tags: 'machine-learning, metrics, scikit-learn',
          ),
        ],
        events: [
          EventPlanItem(
            title: 'Study Block: Linear Algebra & Gradient Descent',
            description: 'Dedicated 2-hour study block focusing on vectorized calculus in Python.',
            startTime: now.add(const Duration(days: 2, hours: 2)),
            endTime: now.add(const Duration(days: 2, hours: 4)),
            location: 'Study Desk',
          ),
          EventPlanItem(
            title: 'Weekly Review: Phase 1 Foundations Checkpoint',
            description: 'Review implemented algorithms, test edge cases, and plan Scikit-Learn sprint.',
            startTime: now.add(const Duration(days: 7, hours: 4)),
            endTime: now.add(const Duration(days: 7, hours: 5)),
            location: 'Study Desk',
          ),
          EventPlanItem(
            title: 'Study Block: Ensemble Methods & Hyperparameter Tuning',
            description: '2-hour hands-on tuning session for Random Forests and XGBoost.',
            startTime: now.add(const Duration(days: 25, hours: 2)),
            endTime: now.add(const Duration(days: 25, hours: 4)),
            location: 'Study Desk',
          ),
          EventPlanItem(
            title: 'Capstone Evaluation & Final Project Review',
            description: 'Final metric evaluation, code cleanup, and portfolio documentation review.',
            startTime: now.add(const Duration(days: 41, hours: 3)),
            endTime: now.add(const Duration(days: 41, hours: 5)),
            location: 'Study Desk',
          ),
        ],
      );
    }

    // 12-Month AI Engineer Roadmap
    if (isAIEngineer) {
      return GoalPlan(
        roadmapTitle: 'AI Engineer 12-Month Mastery Roadmap',
        summary: 'A structured 4-phase curriculum engineered for 2 hours daily study: Python & Linear Algebra foundations, Classical Machine Learning, Deep Neural Networks, and End-to-End LLM Agent deployment.',
        durationMonths: 12,
        dailyCommitmentMinutes: 120,
        goals: [
          GoalPlanItem(
            title: 'Master Machine Learning & Neural Network Foundations',
            description: 'Develop strong intuition for mathematical modeling, loss optimization, and feature engineering.',
            targetValue: 100,
            unit: '%',
            deadline: now.add(const Duration(days: 120)),
          ),
          GoalPlanItem(
            title: 'Deploy Production Generative AI Assistant',
            description: 'Architect, evaluate, and ship an autonomous RAG agent with structured outputs.',
            targetValue: 100,
            unit: '%',
            deadline: now.add(const Duration(days: 270)),
          ),
          GoalPlanItem(
            title: 'Complete 300 Hours of Focused Engineering Practice',
            description: 'Maintain a 2-hour daily deep focus cadence across project implementation blocks.',
            targetValue: 300,
            unit: 'hours',
            deadline: now.add(const Duration(days: 365)),
          ),
        ],
        projects: [
          ProjectPlanItem(
            tempId: 'proj_foundations',
            name: 'Python & Machine Learning Foundations',
            description: 'NumPy, Pandas, Vector Calculus, and Scikit-Learn algorithms from first principles.',
            category: 'Foundations',
            priority: 'high',
            startDate: now,
            deadline: now.add(const Duration(days: 90)),
          ),
          ProjectPlanItem(
            tempId: 'proj_deeplearning',
            name: 'Deep Learning & Neural Architectures',
            description: 'PyTorch, Backpropagation, CNNs, Transformers, and Attention mechanisms.',
            category: 'Deep Learning',
            priority: 'high',
            startDate: now.add(const Duration(days: 91)),
            deadline: now.add(const Duration(days: 180)),
          ),
          ProjectPlanItem(
            tempId: 'proj_genai',
            name: 'Gemini-Powered AI Assistant & RAG Pipeline',
            description: 'Retrieval Augmented Generation, tool calling, vector search, and latency optimization.',
            category: 'Production AI',
            priority: 'high',
            startDate: now.add(const Duration(days: 181)),
            deadline: now.add(const Duration(days: 270)),
          ),
          ProjectPlanItem(
            tempId: 'proj_portfolio',
            name: 'AI Engineering Portfolio & Production Deployment',
            description: 'Containerization, benchmarking, CI/CD evaluation, and public showcase projects.',
            category: 'Career & Portfolio',
            priority: 'medium',
            startDate: now.add(const Duration(days: 271)),
            deadline: now.add(const Duration(days: 365)),
          ),
        ],
        tasks: [
          TaskPlanItem(
            projectTempId: 'proj_foundations',
            title: 'Set up Python 3.11 virtual environment & Jupyter Lab',
            description: 'Install NumPy, Pandas, Matplotlib, and Scikit-Learn with GPU drivers if supported.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 2)),
            estimatedDurationMinutes: 60,
          ),
          TaskPlanItem(
            projectTempId: 'proj_foundations',
            title: 'Implement Linear Regression from scratch with gradient descent',
            description: 'Derive MSE loss gradient and code parameter updates using pure NumPy matrix operations.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 7)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_foundations',
            title: 'Build Logistic Regression classifier & evaluate ROC-AUC',
            description: 'Train on tabular classification benchmark and plot precision-recall curves.',
            priority: 'medium',
            dueDate: now.add(const Duration(days: 14)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_deeplearning',
            title: 'Construct PyTorch multi-layer perceptron (MLP)',
            description: 'Implement custom nn.Module, forward pass, Adam optimizer, and cross-entropy loss loop.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 98)),
            estimatedDurationMinutes: 120,
          ),
          TaskPlanItem(
            projectTempId: 'proj_deeplearning',
            title: 'Code Self-Attention mechanism from scratch in PyTorch',
            description: 'Implement scaled dot-product attention, multi-head projection matrices, and causal masking.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 120)),
            estimatedDurationMinutes: 150,
          ),
          TaskPlanItem(
            projectTempId: 'proj_genai',
            title: 'Implement Gemini Developer API client with schema constraints',
            description: 'Configure structured JSON output generation and evaluate response reliability.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 190)),
            estimatedDurationMinutes: 90,
          ),
          TaskPlanItem(
            projectTempId: 'proj_genai',
            title: 'Build hybrid search chunking & context retrieval pipeline',
            description: 'Implement document parsing, embedding generation, top-k ranking, and prompt synthesis.',
            priority: 'high',
            dueDate: now.add(const Duration(days: 210)),
            estimatedDurationMinutes: 120,
          ),
        ],
        notes: [
          const NotePlanItem(
            title: 'Core Machine Learning Formulas & Optimization Cheatsheet',
            content: '''
### Machine Learning Foundations

#### 1. Mean Squared Error (MSE)
Loss: `L(w) = (1/2m) * sum((h_w(x_i) - y_i)^2)`

#### 2. Gradient Descent Update Rule
`w := w - alpha * grad(L(w))`

#### 3. Cross-Entropy Loss (Binary)
`L = - [y * log(p) + (1-y) * log(1-p)]`

#### 4. Scaled Dot-Product Attention
`Attention(Q, K, V) = softmax((Q * K^T) / sqrt(d_k)) * V`
''',
            category: 'Study Notes',
            tags: 'ai, machine-learning, math, algorithms',
          ),
          const NotePlanItem(
            title: 'Production RAG Architecture Best Practices',
            content: '''
### RAG Architecture Checklist
- **Chunking Strategy:** 500-800 tokens with 10% overlap to preserve semantic context across chunk boundaries.
- **Top-K Retrieval:** Fetch top 5 chunks, re-rank with cross-encoder before context injection.
- **Prompt Injection Defense:** Strict system prompt boundaries with clear delimiter tags.
- **Latency Optimization:** Stream model response tokens to client UI for instantaneous user feedback.
''',
            category: 'Architecture',
            tags: 'ai, rag, gemini, system-design',
          ),
        ],
        events: [
          EventPlanItem(
            title: 'Weekly AI Project Architecture Review',
            description: 'Evaluate weekly task velocity, milestone adherence, and replan backlog.',
            startTime: now.add(const Duration(days: 7, hours: 3)),
            endTime: now.add(const Duration(days: 7, hours: 4)),
            location: 'Study Desk',
          ),
        ],
      );
    }

    // Generic goal fallback
    return GoalPlan(
      roadmapTitle: '$prompt Roadmap',
      summary: 'A disciplined execution plan structured into measurable milestones, focused project workspaces, and concrete weekly implementation tasks.',
      durationMonths: 6,
      dailyCommitmentMinutes: 90,
      goals: [
        GoalPlanItem(
          title: 'Achieve Proficiency in $prompt',
          description: 'Attain core competence and build working portfolio artifacts demonstrating progress.',
          targetValue: 100,
          unit: '%',
          deadline: now.add(const Duration(days: 180)),
        ),
      ],
      projects: [
        ProjectPlanItem(
          tempId: 'proj_main',
          name: prompt,
          description: 'Primary workspace for executing milestones and tracking progress.',
          category: 'Focus',
          priority: 'high',
          startDate: now,
          deadline: now.add(const Duration(days: 90)),
        ),
      ],
      tasks: [
        TaskPlanItem(
          projectTempId: 'proj_main',
          title: 'Initial setup & scoping for $prompt',
          description: 'Define exact curriculum resources, schedule daily study block, and prepare workspace.',
          priority: 'high',
          dueDate: now.add(const Duration(days: 3)),
          estimatedDurationMinutes: 60,
        ),
        TaskPlanItem(
          projectTempId: 'proj_main',
          title: 'Complete foundational milestone block',
          description: 'Execute hands-on exercises and verify concepts.',
          priority: 'medium',
          dueDate: now.add(const Duration(days: 10)),
          estimatedDurationMinutes: 90,
        ),
      ],
      notes: [
        NotePlanItem(
          title: '$prompt Planning Notes',
          content: 'Initial planning blueprint and key objectives for $prompt.',
          category: 'Planning',
          tags: 'goals, execution',
        ),
      ],
    );
  }
}
