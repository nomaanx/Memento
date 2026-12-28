import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/journal/domain/entities/journal_entry.dart';
import '../providers/journal_provider.dart';

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  String _searchQuery = '';
  DateTime? _filterDate;

  final List<String> _moodOptions = [
    'Productive',
    'Grateful',
    'Focused',
    'Calm',
    'Reflective',
    'Challenging',
  ];

  Color _getMoodColor(String? mood, ThemeData theme) {
    switch (mood?.toLowerCase()) {
      case 'productive':
        return Colors.green;
      case 'grateful':
        return Colors.amber;
      case 'focused':
        return Colors.blue;
      case 'calm':
        return Colors.teal;
      case 'reflective':
        return Colors.purple;
      case 'challenging':
        return Colors.orange;
      default:
        return theme.colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final journalState = ref.watch(journalEntriesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Journal & Reflections'),
        actions: [
          if (_filterDate != null)
            IconButton(
              icon: const Icon(Icons.filter_alt_off),
              tooltip: 'Clear Date Filter',
              onPressed: () => setState(() => _filterDate = null),
            ),
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter by Date',
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _filterDate ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                setState(() => _filterDate = picked);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(journalEntriesProvider.notifier).loadEntries(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateEditDialog(context),
        icon: const Icon(Icons.edit_note),
        label: const Text('New Entry'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search reflections & notes...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          if (_filterDate != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
              child: Row(
                children: [
                  Chip(
                    avatar: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Date: ${DateFormat.yMMMd().format(_filterDate!)}'),
                    onDeleted: () => setState(() => _filterDate = null),
                  ),
                ],
              ),
            ),
          Expanded(
            child: journalState.when(
              loading: () => const MementoLoadingState(),
              error: (e, _) => MementoErrorState(
                description: 'Failed to load journal entries: $e',
                onRetry: () => ref.read(journalEntriesProvider.notifier).loadEntries(),
              ),
              data: (entries) {
                final filtered = entries.where((entry) {
                  if (_filterDate != null) {
                    final sameDay = entry.date.year == _filterDate!.year &&
                        entry.date.month == _filterDate!.month &&
                        entry.date.day == _filterDate!.day;
                    if (!sameDay) return false;
                  }
                  if (_searchQuery.isNotEmpty) {
                    final matchTitle = entry.title.toLowerCase().contains(_searchQuery);
                    final matchContent = entry.content.toLowerCase().contains(_searchQuery);
                    final matchMood = entry.mood?.toLowerCase().contains(_searchQuery) ?? false;
                    return matchTitle || matchContent || matchMood;
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return MementoEmptyState(
                    title: _searchQuery.isEmpty && _filterDate == null
                        ? 'Your journal is empty'
                        : 'No matching entries',
                    description: _searchQuery.isEmpty && _filterDate == null
                        ? 'Capture your daily thoughts, reflections, and mindset.'
                        : 'Try adjusting your filters or search keywords.',
                    icon: Icons.book_outlined,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.m),
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return _buildEntryCard(entry, theme);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(JournalEntry entry, ThemeData theme) {
    final moodColor = _getMoodColor(entry.mood, theme);

    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.m),
      onTap: () => _showEntryDetailsDialog(entry, theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateFormat.yMMMd().format(entry.date),
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              if (entry.mood != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: moodColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    entry.mood!,
                    style: TextStyle(color: moodColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20),
                onSelected: (val) {
                  if (val == 'edit') {
                    _showCreateEditDialog(context, entry: entry);
                  } else if (val == 'delete') {
                    _deleteEntryWithConfirm(entry);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Entry')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Entry', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            entry.title,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            entry.content,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _showEntryDetailsDialog(JournalEntry entry, ThemeData theme) async {
    final moodColor = _getMoodColor(entry.mood, theme);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  DateFormat.yMMMMd().format(entry.date),
                  style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
                ),
                if (entry.mood != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: moodColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      entry.mood!,
                      style: TextStyle(color: moodColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(entry.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            entry.content,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showCreateEditDialog(context, entry: entry);
            },
            child: const Text('Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteEntryWithConfirm(JournalEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Journal Entry'),
        content: Text('Delete "${entry.title}"? This cannot be undone.'),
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
      await ref.read(journalEntriesProvider.notifier).deleteEntry(entry.id);
    }
  }

  Future<void> _showCreateEditDialog(BuildContext context, {JournalEntry? entry}) async {
    final titleController = TextEditingController(text: entry?.title ?? '');
    final contentController = TextEditingController(text: entry?.content ?? '');
    DateTime entryDate = entry?.date ?? DateTime.now();
    String? selectedMood = entry?.mood ?? 'Productive';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(entry == null ? 'New Journal Reflection' : 'Edit Reflection'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Title *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  TextField(
                    controller: contentController,
                    decoration: const InputDecoration(
                      labelText: 'What is on your mind today? *',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 5,
                  ),
                  const SizedBox(height: AppSpacing.m),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event),
                    title: Text('Date: ${DateFormat.yMMMd().format(entryDate)}'),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: entryDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setDialogState(() => entryDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.s),
                  const Text('How are you feeling today?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    children: _moodOptions.map((mood) {
                      final isSelected = selectedMood == mood;
                      return ChoiceChip(
                        label: Text(mood),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => selectedMood = mood),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  final content = contentController.text.trim();
                  if (title.isEmpty || content.isEmpty) return;
                  final userId = ref.read(authStateProvider.notifier).currentUser?.uid ?? 'anonymous';

                  if (entry == null) {
                    final newEntry = JournalEntry(
                      id: const Uuid().v4(),
                      title: title,
                      content: content,
                      date: entryDate,
                      mood: selectedMood,
                      createdAt: DateTime.now(),
                      updatedAt: DateTime.now(),
                      userId: userId,
                    );
                    await ref.read(journalEntriesProvider.notifier).addEntry(newEntry);
                  } else {
                    final updated = entry.copyWith(
                      title: title,
                      content: content,
                      date: entryDate,
                      mood: selectedMood,
                      updatedAt: DateTime.now(),
                    );
                    await ref.read(journalEntriesProvider.notifier).updateEntry(updated);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Entry'),
              ),
            ],
          );
        },
      ),
    );
  }
}
