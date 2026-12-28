import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';
import '../providers/calendar_provider.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final eventsState = ref.watch(calendarEventsProvider);
    final tasksState = ref.watch(tasksProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar & Schedule'),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: 'Today',
            onPressed: () {
              setState(() {
                _focusedDay = DateTime.now();
                _selectedDay = DateTime.now();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(calendarEventsProvider.notifier).loadEvents(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateEditEventDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Event'),
      ),
      body: eventsState.when(
        loading: () => const MementoLoadingState(),
        error: (e, _) => MementoErrorState(
          description: 'Failed to load calendar events: $e',
          onRetry: () => ref.read(calendarEventsProvider.notifier).loadEvents(),
        ),
        data: (events) {
          final tasks = tasksState.value ?? [];

          // Events and tasks for the selected day
          final dayEvents = events.where((e) => _isSameDay(e.startTime, _selectedDay)).toList();
          final dayTasks = tasks.where((t) => t.dueDate != null && _isSameDay(t.dueDate!, _selectedDay)).toList();

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(AppSpacing.m),
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: TableCalendar(
                  firstDay: DateTime.now().subtract(const Duration(days: 365 * 2)),
                  lastDay: DateTime.now().add(const Duration(days: 365 * 2)),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) => _isSameDay(_selectedDay, day),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  onFormatChanged: (format) {
                    setState(() => _calendarFormat = format);
                  },
                  eventLoader: (day) {
                    final evs = events.where((e) => _isSameDay(e.startTime, day)).length;
                    final tsks = tasks.where((t) => t.dueDate != null && _isSameDay(t.dueDate!, day)).length;
                    return List.filled(evs + tsks, 'item');
                  },
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: BoxDecoration(
                      color: theme.colorScheme.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: true,
                    titleCentered: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('EEEE, MMM d, yyyy').format(_selectedDay),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${dayEvents.length} events • ${dayTasks.length} tasks',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: dayEvents.isEmpty && dayTasks.isEmpty
                    ? const Center(
                        child: Text(
                          'No schedule entries for this day.\nTap "Add Event" to schedule something.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.l),
                        children: [
                          if (dayEvents.isNotEmpty) ...[
                            Text(
                              'EVENTS',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s),
                            ...dayEvents.map((e) => _buildEventTile(e, theme)),
                            const SizedBox(height: AppSpacing.l),
                          ],
                          if (dayTasks.isNotEmpty) ...[
                            Text(
                              'TASKS DUE',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s),
                            ...dayTasks.map((t) => _buildTaskTile(t, theme)),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEventTile(CalendarEvent event, ThemeData theme) {
    final timeStr = event.isAllDay
        ? 'All Day'
        : DateFormat.jm().format(event.startTime) +
            (event.endTime != null ? ' - ${DateFormat.jm().format(event.endTime!)}' : '');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      child: MementoCard(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.event, color: theme.colorScheme.onPrimaryContainer, size: 20),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  timeStr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (event.location != null && event.location!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      const SizedBox(width: 4),
                      Text(
                        event.location!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
                if (event.description != null && event.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(event.description!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 20),
            onSelected: (val) {
              if (val == 'edit') {
                _showCreateEditEventDialog(context, event: event);
              } else if (val == 'delete') {
                _deleteEventWithConfirm(event);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildTaskTile(AppTask task, ThemeData theme) {
    final isDone = task.status == 'completed';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      child: MementoCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
        onTap: () => context.push('/tasks/${task.id}'),
        child: Row(
        children: [
          IconButton(
            icon: Icon(
              isDone ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isDone ? Colors.green : theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            onPressed: () {
              ref.read(tasksProvider.notifier).updateTask(
                task.copyWith(status: isDone ? 'pending' : 'completed'),
              );
            },
          ),
          Expanded(
            child: Text(
              task.title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                decoration: isDone ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (task.priority != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                task.priority!,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(width: AppSpacing.s),
          const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
        ],
      ),
    ),
    );
  }

  Future<void> _deleteEventWithConfirm(CalendarEvent event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Event'),
        content: Text('Delete "${event.title}" from schedule?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(calendarEventsProvider.notifier).deleteEvent(event.id);
    }
  }

  Future<void> _showCreateEditEventDialog(BuildContext context, {CalendarEvent? event}) async {
    final titleController = TextEditingController(text: event?.title ?? '');
    final descController = TextEditingController(text: event?.description ?? '');
    final locController = TextEditingController(text: event?.location ?? '');
    DateTime startTime = event?.startTime ?? _selectedDay;
    DateTime? endTime = event?.endTime;
    bool isAllDay = event?.isAllDay ?? false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(event == null ? 'Schedule Event' : 'Edit Event'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Event Title *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()),
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: locController,
                    decoration: const InputDecoration(labelText: 'Location (optional)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('All Day Event'),
                    value: isAllDay,
                    onChanged: (val) => setDialogState(() => isAllDay = val),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time),
                    title: Text('Start: ${DateFormat('MMM d, yyyy - ').format(startTime)}${isAllDay ? 'All Day' : DateFormat.jm().format(startTime)}'),
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: ctx,
                        initialDate: startTime,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (pickedDate != null && ctx.mounted) {
                        TimeOfDay pickedTime = TimeOfDay.fromDateTime(startTime);
                        if (!isAllDay) {
                          final t = await showTimePicker(context: ctx, initialTime: pickedTime);
                          if (t != null) pickedTime = t;
                        }
                        setDialogState(() {
                          startTime = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            isAllDay ? 0 : pickedTime.hour,
                            isAllDay ? 0 : pickedTime.minute,
                          );
                        });
                      }
                    },
                  ),
                  if (!isAllDay)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.timer_off_outlined),
                      title: Text(endTime == null ? 'Add End Time (optional)' : 'End: ${DateFormat.jm().format(endTime!)}'),
                      trailing: endTime != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setDialogState(() => endTime = null),
                            )
                          : null,
                      onTap: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay.fromDateTime(endTime ?? startTime.add(const Duration(hours: 1))),
                        );
                        if (t != null) {
                          setDialogState(() {
                            endTime = DateTime(
                              startTime.year,
                              startTime.month,
                              startTime.day,
                              t.hour,
                              t.minute,
                            );
                          });
                        }
                      },
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;
                  final userId = ref.read(authStateProvider.notifier).currentUser?.uid ?? 'anonymous';

                  if (event == null) {
                    final newEvent = CalendarEvent(
                      id: const Uuid().v4(),
                      title: title,
                      description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                      location: locController.text.trim().isEmpty ? null : locController.text.trim(),
                      startTime: startTime,
                      endTime: endTime,
                      isAllDay: isAllDay,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                      userId: userId,
                    );
                    await ref.read(calendarEventsProvider.notifier).addEvent(newEvent);
                  } else {
                    final updated = event.copyWith(
                      title: title,
                      description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                      location: locController.text.trim().isEmpty ? null : locController.text.trim(),
                      startTime: startTime,
                      endTime: endTime,
                      isAllDay: isAllDay,
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(calendarEventsProvider.notifier).updateEvent(updated);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}
