import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import '../../domain/entities/app_document.dart';
import '../../domain/repositories/document_repository.dart';
import '../../data/datasources/document_local_data_source.dart';
import '../../data/repositories/document_repository_impl.dart';

final documentLocalDataSourceProvider = Provider<DocumentLocalDataSource>((ref) {
  return DocumentLocalDataSourceImpl(DatabaseHelper.instance);
});

final documentRepositoryProvider = Provider<DocumentRepository>((ref) {
  final localDataSource = ref.watch(documentLocalDataSourceProvider);
  return DocumentRepositoryImpl(localDataSource);
});

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<AppDocument>>(
  DocumentsNotifier.new,
);

class DocumentsNotifier extends AsyncNotifier<List<AppDocument>> {
  DocumentRepository get _repository => ref.read(documentRepositoryProvider);
  String get _userId =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? '';

  @override
  FutureOr<List<AppDocument>> build() async {
    ref.watch(authStateProvider);
    if (_userId.isEmpty) return [];
    return _repository.getDocuments(_userId);
  }

  Future<void> loadDocuments() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getDocuments(_userId));
  }

  Future<void> addDocument(AppDocument doc) async {
    await _repository.saveDocument(doc);
    await loadDocuments();
  }

  Future<void> deleteDocument(String id) async {
    await _repository.deleteDocument(id);
    await loadDocuments();
  }
}
