import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/journal_repository.dart';
import '../datasources/journal_local_data_source.dart';

class JournalRepositoryImpl implements JournalRepository {
  final JournalLocalDataSource _localDataSource;

  JournalRepositoryImpl(this._localDataSource);

  @override
  Future<List<JournalEntry>> getEntries(String userId) async {
    return _localDataSource.getEntries(userId);
  }

  @override
  Future<JournalEntry?> getEntryById(String id) async {
    return _localDataSource.getEntryById(id);
  }

  @override
  Future<void> createEntry(JournalEntry entry) async {
    return _localDataSource.createEntry(entry);
  }

  @override
  Future<void> updateEntry(JournalEntry entry) async {
    return _localDataSource.updateEntry(entry);
  }

  @override
  Future<void> deleteEntry(String id) async {
    return _localDataSource.deleteEntry(id);
  }
}
