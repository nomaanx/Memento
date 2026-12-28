import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

/// Returns deterministic role-specific verification questions.
List<String> getRoleVerificationQuestions(String roleTag) {
  switch (roleTag.toUpperCase()) {
    case 'ENGINEER':
      return const [
        'What did you ship or verify (test, PR, or build)?',
        'Are there any edge cases or follow-ups left?',
        'Is documentation/config updated?',
      ];
    case 'BDE':
    case 'MARKETING':
      return const [
        'What measurable outcome happened (replies, leads, post published)?',
        'What is the next follow-up date/action?',
        'Any objection or insight worth saving?',
      ];
    case 'CEO':
    case 'OPS':
    default:
      return const [
        'What decision or deliverable is now finalized?',
        'Does this move a 2027 goal milestone forward?',
        'What is the single next step?',
      ];
  }
}

class TaskCompletionReviewSheet extends ConsumerStatefulWidget {
  final AppTask task;
  final String roleTag;

  const TaskCompletionReviewSheet({
    super.key,
    required this.task,
    this.roleTag = 'CEO',
  });

  @override
  ConsumerState<TaskCompletionReviewSheet> createState() =>
      _TaskCompletionReviewSheetState();
}

class _TaskCompletionReviewSheetState
    extends ConsumerState<TaskCompletionReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  late final List<String> _questions;
  late final List<TextEditingController> _controllers;
  bool _isSubmitting = false;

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

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final qaList = [
        for (int i = 0; i < _questions.length; i++)
          {
            'q': _questions[i],
            'a': _controllers[i].text.trim(),
          },
      ];

      final db = await DatabaseHelper.instance.database;
      await db.insert('task_completion_logs', {
        'id': const Uuid().v4(),
        'userId': widget.task.userId,
        'taskId': widget.task.id,
        'roleTag': widget.roleTag,
        'qaJson': jsonEncode(qaList),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });

      await ref.read(tasksProvider.notifier).updateTask(
            widget.task.copyWith(status: 'completed'),
          );

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task completed successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not complete task: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                  'Complete "${widget.task.title}"',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Role: ${widget.roleTag} • Permanent completion log',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                Wrap(
                  spacing: AppSpacing.s,
                  children: ['Done & Verified', 'Needs Follow-up', 'Blocked'].map((chip) {
                    return ActionChip(
                      label: Text(chip),
                      onPressed: () {
                        if (_controllers.isNotEmpty && _controllers.first.text.isEmpty) {
                          _controllers.first.text = chip;
                        }
                      },
                    );
                  }).toList(),
                ),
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
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Confirm Completion'),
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
