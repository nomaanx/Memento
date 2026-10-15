import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/journal_repository.dart';
import '../../data/datasources/journal_local_data_source.dart';
import '../../data/repositories/journal_repository_impl.dart';

final journalLocalDataSourceProvider = Provider<JournalLocalDataSource>((ref) {
  return JournalLocalDataSourceImpl(DatabaseHelper.instance);
});

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  final localDataSource = ref.watch(journalLocalDataSourceProvider);
  return JournalRepositoryImpl(localDataSource);
});

final journalEntriesProvider =
    AsyncNotifierProvider<JournalNotifier, List<JournalEntry>>(
  JournalNotifier.new,
);

class JournalNotifier extends AsyncNotifier<List<JournalEntry>> {
  JournalRepository get _repository => ref.read(journalRepositoryProvider);
  String get _userId =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? '';

  @override
  FutureOr<List<JournalEntry>> build() async {
    ref.watch(authStateProvider);
    if (_userId.isEmpty) return [];
    return _repository.getEntries(_userId);
  }

  Future<void> loadEntries() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getEntries(_userId));
  }

  Future<void> addEntry(JournalEntry entry) async {
    await _repository.createEntry(entry);
    await loadEntries();
  }

  Future<void> updateEntry(JournalEntry entry) async {
    await _repository.updateEntry(entry);
    await loadEntries();
  }

  Future<void> deleteEntry(String id) async {
    await _repository.deleteEntry(id);
    await loadEntries();
  }
}
