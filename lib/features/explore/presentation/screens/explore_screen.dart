import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/core/widgets/memento_state_views.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/notes/presentation/providers/note_provider.dart';
import 'package:memento/features/explore/domain/entities/quote.dart';
import '../providers/explore_provider.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final quotesState = ref.watch(exploreQuotesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore & REST Feeds'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Feed',
            onPressed: () => ref.read(exploreQuotesProvider.notifier).refreshQuotes(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
            child: Row(
              children: [
                Icon(Icons.api_outlined, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Text(
                    'REST/JSON Syllabus Demo • Powered by Dio & DummyJSON API',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search quotes or authors...',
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
          Expanded(
            child: quotesState.when(
              loading: () => const MementoLoadingState(),
              error: (e, _) => MementoErrorState(
                title: 'Network Error',
                description: 'Failed to fetch quotes from remote API: $e\nPlease check your internet connection.',
                onRetry: () => ref.read(exploreQuotesProvider.notifier).refreshQuotes(),
              ),
              data: (quotes) {
                final filtered = quotes.where((q) {
                  if (_searchQuery.isEmpty) return true;
                  return q.quote.toLowerCase().contains(_searchQuery) ||
                      q.author.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return const MementoEmptyState(
                    title: 'No quotes found',
                    description: 'Try adjusting your search terms or refresh the feed.',
                    icon: Icons.format_quote_outlined,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(exploreQuotesProvider.notifier).refreshQuotes(),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.m),
                    itemBuilder: (context, index) {
                      final quote = filtered[index];
                      return _buildQuoteCard(quote, theme);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuoteCard(Quote quote, ThemeData theme) {
    return MementoCard(
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.format_quote, color: theme.colorScheme.primary, size: 28),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  quote.quote,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '— ${quote.author}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.secondary,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.copy, size: 18),
                    tooltip: 'Copy to clipboard',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '"${quote.quote}" — ${quote.author}'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Quote copied to clipboard!')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    tooltip: 'Save to Notes',
                    onPressed: () => _saveQuoteToNotes(quote),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _saveQuoteToNotes(Quote quote) async {
    final userId = ref.read(authStateProvider.notifier).currentUser?.uid ?? 'anonymous';
    final note = Note(
      id: const Uuid().v4(),
      title: 'Quote by ${quote.author}',
      content: '> "${quote.quote}"\n\n— *${quote.author}*',
      category: 'Inspiration',
      tags: 'quote, inspiration',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      userId: userId,
    );

    await ref.read(notesProvider.notifier).addNote(note);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quote saved into your Memento Notes!')),
      );
    }
  }
}
