import 'package:material_ui/material_ui.dart';
// ignore: deprecated_member_use - required for table_calendar Material ancestor compatibility
import 'package:flutter/material.dart' as fm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';
import 'package:memento/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;

  DateTime _normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  void _jumpTo(DateTime target) {
    setState(() {
      _focusedDay = target;
      _selectedDay = target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();
    final eventsAsync = ref.watch(calendarEventsProvider);
    final tasksAsync = ref.watch(tasksProvider);

    final events = eventsAsync.value ?? const <CalendarEvent>[];
    final tasks = tasksAsync.value ?? const <AppTask>[];
    final selectedKey = _normalize(_selectedDay);

    final dayEvents = events
        .where((e) => _normalize(e.startTime) == selectedKey)
        .toList();
    final dayTasks = tasks
        .where((t) => t.dueDate != null && _normalize(t.dueDate!) == selectedKey)
        .toList();

    return Scaffold(
      appBar: MementoAppBar(
        title: 'Calendar & Schedule',
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New Task',
            onPressed: () => context.push('/tasks/create'),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l,
                  vertical: AppSpacing.s,
                ),
                child: Row(
                  children: [
                    ActionChip(
                      label: const Text('Today'),
                      onPressed: () => _jumpTo(DateTime.now()),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ActionChip(
                      label: const Text('Jan 2027'),
                      onPressed: () => _jumpTo(DateTime(2027, 1, 15)),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ActionChip(
                      label: const Text('Feb Umrah'),
                      onPressed: () => _jumpTo(DateTime(2027, 2, 15)),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ActionChip(
                      label: const Text('Apr UAE'),
                      onPressed: () => _jumpTo(DateTime(2027, 4, 15)),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ActionChip(
                      label: const Text('Q3'),
                      onPressed: () => _jumpTo(DateTime(2027, 7, 15)),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ActionChip(
                      label: const Text('Q4'),
                      onPressed: () => _jumpTo(DateTime(2027, 10, 15)),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    ChoiceChip(
                      label: const Text('Month'),
                      selected: _calendarFormat == CalendarFormat.month,
                      onSelected: (_) =>
                          setState(() => _calendarFormat = CalendarFormat.month),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      label: const Text('2 Weeks'),
                      selected: _calendarFormat == CalendarFormat.twoWeeks,
                      onSelected: (_) => setState(
                        () => _calendarFormat = CalendarFormat.twoWeeks,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      label: const Text('Week'),
                      selected: _calendarFormat == CalendarFormat.week,
                      onSelected: (_) =>
                          setState(() => _calendarFormat = CalendarFormat.week),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: MementoCard(
                  padding: const EdgeInsets.all(AppSpacing.s),
                  child: fm.Material(
                    type: fm.MaterialType.transparency,
                    child: TableCalendar<Object>(
                    firstDay: DateTime(2025, 1, 1),
                    lastDay: DateTime(2032, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    sixWeekMonthsEnforced: false,
                    shouldFillViewport: false,
                    rowHeight: 42,
                    daysOfWeekHeight: 24,
                    availableGestures: AvailableGestures.horizontalSwipe,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                    ),
                    eventLoader: (day) {
                      final k = _normalize(day);
                      final list = <Object>[];
                      list.addAll(events.where((e) => _normalize(e.startTime) == k));
                      list.addAll(tasks.where(
                          (t) => t.dueDate != null && _normalize(t.dueDate!) == k));
                      return list;
                    },
                  ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.l,
                  AppSpacing.l,
                  AppSpacing.l,
                  AppSpacing.s,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat('EEEE, MMM d, yyyy').format(_selectedDay),
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Text(
                      '${dayEvents.length + dayTasks.length} items',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (dayEvents.isEmpty && dayTasks.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  child: MementoCard(
                    child: Column(
                      children: [
                        const Text('No schedule entries for this day.'),
                        const SizedBox(height: AppSpacing.m),
                        Wrap(
                          spacing: AppSpacing.s,
                          children: [
                            ElevatedButton(
                              onPressed: () => context.push('/tasks/create'),
                              child: const Text('+ Add Task'),
                            ),
                            OutlinedButton(
                              onPressed: () => _jumpTo(DateTime(2027, 1, 15)),
                              child: const Text('Jump to Jan 2027'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildListDelegate([
                  for (final e in dayEvents)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.l,
                        vertical: AppSpacing.xs,
                      ),
                      child: MementoCard(
                        child: Row(
                          children: [
                            Icon(Icons.event, size: 18, color: theme.colorScheme.primary),
                            const SizedBox(width: AppSpacing.m),
                            Expanded(
                              child: Text(
                                e.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  for (final t in dayTasks)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.l,
                        vertical: AppSpacing.xs,
                      ),
                      child: MementoCard(
                        onTap: () => context.push('/tasks/${t.id}'),
                        child: Row(
                          children: [
                            Icon(
                              t.status == 'completed'
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 18,
                              color: TaskDueDateUtils.isTaskOverdue(t)
                                  ? semantic?.urgent
                                  : theme.colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.m),
                            Expanded(
                              child: Text(
                                t.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xl),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
