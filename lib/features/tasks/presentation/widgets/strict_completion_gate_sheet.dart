import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/features/command_center/domain/founder_metrics_utils.dart';
import 'package:memento/features/tasks/presentation/widgets/task_completion_review_sheet.dart';

class StrictCompletionGateSheet extends ConsumerStatefulWidget {
  final String userId;
  final String entityType;
  final String entityId;
  final String title;
  final String roleTag;
  final Future<void> Function() onVerifiedComplete;

  const StrictCompletionGateSheet({
    super.key,
    required this.userId,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.roleTag = 'CEO',
    required this.onVerifiedComplete,
  });

  @override
  ConsumerState<StrictCompletionGateSheet> createState() =>
      _StrictCompletionGateSheetState();
}

class _StrictCompletionGateSheetState
    extends ConsumerState<StrictCompletionGateSheet> {
  final _formKey = GlobalKey<FormState>();
  late final List<String> _questions;
  late final List<TextEditingController> _controllers;
  bool _isSubmitting = false;
  GateEvaluationResult? _lastResult;

  @override
  void initState() {
    super.initState();
    _questions = getRoleVerificationQuestions(widget.roleTag);
    _controllers = List.generate(_questions.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _evaluateAndComplete() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _lastResult = null;
    });

    final answers = _controllers.map((c) => c.text.trim()).toList();
    final eval = FounderMetricsUtils.evaluateAnswersOffline(answers);

    if (!eval.passed) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _lastResult = eval;
      });
      return;
    }

    try {
      final qaList = [
        for (int i = 0; i < _questions.length; i++)
          {'q': _questions[i], 'a': answers[i]},
      ];
      final db = await DatabaseHelper.instance.database;
      await db.insert('completion_gate_logs', {
        'id': const Uuid().v4(),
        'userId': widget.userId,
        'entityType': widget.entityType,
        'entityId': widget.entityId,
        'roleTag': widget.roleTag,
        'qaJson': jsonEncode(qaList),
        'score': eval.score,
        'feedback': eval.feedback,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      await widget.onVerifiedComplete();

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Verified (${eval.score.toStringAsFixed(1)}/10) and completed.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Completion failed: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.l,
          right: AppSpacing.l,
          top: AppSpacing.l,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.l,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Strict Completion Gate',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.title} • ${widget.roleTag} (Min 7.0/10 required)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                if (_lastResult != null && !_lastResult!.passed) ...[
                  const SizedBox(height: AppSpacing.m),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.m),
                    decoration: BoxDecoration(
                      color: semantic?.urgentTint ?? Colors.red.withValues(alpha: 0.1),
                      border: Border.all(color: semantic?.urgent ?? Colors.red),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Blocked (${_lastResult!.score.toStringAsFixed(1)}/10): ${_lastResult!.feedback}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: semantic?.urgent ?? Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.m),
                for (int i = 0; i < _questions.length; i++) ...[
                  Text(_questions[i], style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _controllers[i],
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: AppSpacing.m),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _evaluateAndComplete,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Verify & Complete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
