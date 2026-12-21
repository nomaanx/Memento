import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/signalos/data/signalos_client.dart';
import 'package:memento/features/signalos/data/signalos_repository.dart';
import 'package:memento/features/signalos/domain/entities/signalos_models.dart';

final signalOsClientProvider = Provider<SignalOsClient>((ref) {
  return SignalOsClient();
});

final signalOsRepositoryProvider = Provider<SignalOsRepository>((ref) {
  return SignalOsRepository(client: ref.watch(signalOsClientProvider));
});

class SignalOsState {
  final SignalOsPulse pulse;
  final List<SignalOsLead> leads;
  final List<SignalOsProposal> proposals;
  final int pendingOutboxCount;

  const SignalOsState({
    this.pulse = const SignalOsPulse(),
    this.leads = const [],
    this.proposals = const [],
    this.pendingOutboxCount = 0,
  });
}

final signalOsProvider =
    AsyncNotifierProvider<SignalOsNotifier, SignalOsState>(
  SignalOsNotifier.new,
);

class SignalOsNotifier extends AsyncNotifier<SignalOsState> {
  SignalOsRepository get _repo => ref.read(signalOsRepositoryProvider);
  String get _userId =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? '';

  @override
  FutureOr<SignalOsState> build() async {
    ref.watch(authStateProvider);
    if (_userId.isEmpty) return const SignalOsState();
    return _loadState();
  }

  Future<SignalOsState> _loadState() async {
    final pulse = await _repo.fetchPulseWithFallback(_userId);
    final leads = await _repo.getCachedLeads(_userId);
    final proposals = await _repo.getCachedProposals(_userId);
    final outboxCount = await _repo.getPendingOutboxCount(_userId);
    return SignalOsState(
      pulse: pulse,
      leads: leads,
      proposals: proposals,
      pendingOutboxCount: outboxCount,
    );
  }

  Future<void> refresh() async {
    if (_userId.isEmpty) return;
    state = await AsyncValue.guard(_loadState);
  }

  Future<void> actOnProposal({
    required SignalOsProposal proposal,
    required String action,
    String? editedSubject,
    String? editedBody,
  }) async {
    if (_userId.isEmpty) return;
    await _repo.enqueueProposalAction(
      userId: _userId,
      proposal: proposal,
      action: action,
      editedSubject: editedSubject,
      editedBody: editedBody,
    );
    await refresh();
  }
}
