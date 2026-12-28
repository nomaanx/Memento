import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

/// Shows a confirmation dialog before permanently marking [task] as completed.
///
/// Returns `true` if the task was persisted as completed, `false` otherwise.
Future<bool> showCompleteTaskConfirmationDialog({
  required BuildContext context,
  required WidgetRef ref,
  required AppTask task,
}) async {
  if (task.status == 'completed') return false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _CompleteTaskDialog(
      task: task,
      onConfirm: () async {
        await ref.read(tasksProvider.notifier).updateTask(
              task.copyWith(status: 'completed'),
            );
      },
    ),
  );

  return result ?? false;
}

class _CompleteTaskDialog extends StatefulWidget {
  final AppTask task;
  final Future<void> Function() onConfirm;

  const _CompleteTaskDialog({
    required this.task,
    required this.onConfirm,
  });

  @override
  State<_CompleteTaskDialog> createState() => _CompleteTaskDialogState();
}

class _CompleteTaskDialogState extends State<_CompleteTaskDialog> {
  bool _isSubmitting = false;

  Future<void> _handleConfirm() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      await widget.onConfirm();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task completed successfully.'),
        ),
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
    return AlertDialog(
      title: const Text('Complete this task?'),
      content: SingleChildScrollView(
        child: Text(
          "Are you sure you have completed '${widget.task.title}'? "
          'Once confirmed, this task will be permanently marked as completed '
          'and cannot be reopened or undone.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _handleConfirm,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirm Completion'),
        ),
      ],
    );
  }
}
