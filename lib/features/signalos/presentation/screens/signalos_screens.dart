import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/signalos/domain/entities/signalos_models.dart';
import 'package:memento/features/signalos/presentation/providers/signalos_provider.dart';

class SignalOsPulseCard extends ConsumerWidget {
  const SignalOsPulseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();
    final signalOsAsync = ref.watch(signalOsProvider);
    final data = signalOsAsync.value ?? const SignalOsState();
    final pulse = data.pulse;

    return MementoCard(
      onTap: () => context.push('/signalos'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SignalOS Pulse',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pulse.isOffline
                      ? (semantic?.lowPriorityTint ?? theme.colorScheme.surfaceContainerHighest)
                      : (semantic?.completedTint ?? Colors.green.withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  pulse.isOffline ? 'Offline · Cached' : 'Connected',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: pulse.isOffline
                        ? (semantic?.lowPriority ?? theme.colorScheme.onSurface)
                        : (semantic?.completed ?? Colors.green),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          Wrap(
            spacing: AppSpacing.l,
            runSpacing: AppSpacing.s,
            children: [
              Text('Pending SLA: ${pulse.pendingApprovals}', style: theme.textTheme.bodySmall),
              Text('Hot Replies: ${pulse.hotReplies}', style: theme.textTheme.bodySmall),
              if (data.pendingOutboxCount > 0)
                Text('Outbox: ${data.pendingOutboxCount}', style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class SignalOsPulseScreen extends ConsumerWidget {
  const SignalOsPulseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(signalOsProvider).value ?? const SignalOsState();
    final pulse = state.pulse;

    return Scaffold(
      appBar: MementoAppBar(
        title: 'SignalOS',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(signalOsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(signalOsProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.l),
          children: [
            const SignalOsPulseCard(),
            const SizedBox(height: AppSpacing.l),
            MementoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mailbox Daily Quotas', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: AppSpacing.m),
                  for (int i = 0; i < pulse.mailboxLimits.length; i++) ...[
                    Text(
                      'Mailbox ${i + 1}: ${i < pulse.mailboxQuotas.length ? pulse.mailboxQuotas[i] : 0}/${pulse.mailboxLimits[i]}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: pulse.mailboxLimits[i] > 0
                          ? ((i < pulse.mailboxQuotas.length ? pulse.mailboxQuotas[i] : 0) / pulse.mailboxLimits[i]).clamp(0.0, 1.0)
                          : 0.0,
                    ),
                    const SizedBox(height: AppSpacing.s),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => context.push('/signalos/leads'),
                    icon: const Icon(Icons.person_search_outlined),
                    label: const Text('Lead Finder'),
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/signalos/proposals'),
                    icon: const Icon(Icons.mark_email_read_outlined),
                    label: const Text('Proposals'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SignalOsLeadsScreen extends ConsumerStatefulWidget {
  const SignalOsLeadsScreen({super.key});

  @override
  ConsumerState<SignalOsLeadsScreen> createState() => _SignalOsLeadsScreenState();
}

class _SignalOsLeadsScreenState extends ConsumerState<SignalOsLeadsScreen> {
  String _selectedSource = 'All';
  bool _verifiedOnly = false;
  static const List<String> _sources = [
    'All',
    'Google Places',
    'Reddit',
    'LinkedIn',
    'Instagram',
    'Facebook',
    'X',
  ];

  @override
  Widget build(BuildContext context) {
    final leads = (ref.watch(signalOsProvider).value?.leads ?? const <SignalOsLead>[])
        .where((l) => _selectedSource == 'All' || l.source == _selectedSource)
        .where((l) => !_verifiedOnly || l.emailVerified)
        .toList();

    return Scaffold(
      appBar: const MementoAppBar(title: 'SignalOS Lead Finder'),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.s),
            child: Row(
              children: [
                ..._sources.map((s) => Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.s),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _selectedSource == s,
                        onSelected: (_) => setState(() => _selectedSource = s),
                      ),
                    )),
                FilterChip(
                  label: const Text('Verified Email'),
                  selected: _verifiedOnly,
                  onSelected: (v) => setState(() => _verifiedOnly = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: leads.isEmpty
                ? const Center(child: Text('No cached leads match your filters.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.l),
                    itemCount: leads.length,
                    itemBuilder: (context, index) {
                      final lead = leads[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s),
                        child: MementoCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(lead.company),
                            subtitle: Text('${lead.source} • ICP ${lead.icpScore}'),
                            trailing: Text(lead.status),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class SignalOsProposalsScreen extends ConsumerWidget {
  const SignalOsProposalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proposals = ref.watch(signalOsProvider).value?.proposals ?? const <SignalOsProposal>[];

    return Scaffold(
      appBar: const MementoAppBar(title: 'SignalOS Proposals'),
      body: proposals.isEmpty
          ? const Center(child: Text('No cached proposals.'))
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.l),
              itemCount: proposals.length,
              itemBuilder: (context, index) {
                final p = proposals[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.m),
                  child: MementoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.subject, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(p.body, maxLines: 3, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: AppSpacing.m),
                        Wrap(
                          spacing: AppSpacing.s,
                          children: [
                            ElevatedButton(
                              onPressed: () => ref.read(signalOsProvider.notifier).actOnProposal(proposal: p, action: 'approve'),
                              child: const Text('Approve & Send'),
                            ),
                            OutlinedButton(
                              onPressed: () => ref.read(signalOsProvider.notifier).actOnProposal(proposal: p, action: 'hold'),
                              child: const Text('Hold'),
                            ),
                            TextButton(
                              onPressed: () => ref.read(signalOsProvider.notifier).actOnProposal(proposal: p, action: 'reject'),
                              child: const Text('Reject'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
