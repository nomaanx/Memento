import '../../domain/entities/app_document.dart';
import '../../domain/repositories/document_repository.dart';
import '../datasources/document_local_data_source.dart';

class DocumentRepositoryImpl implements DocumentRepository {
  final DocumentLocalDataSource _localDataSource;

  DocumentRepositoryImpl(this._localDataSource);

  @override
  Future<List<AppDocument>> getDocuments(String userId) async {
    return _localDataSource.getDocuments(userId);
  }

  @override
  Future<AppDocument?> getDocumentById(String id) async {
    return _localDataSource.getDocumentById(id);
  }

  @override
  Future<void> saveDocument(AppDocument document) async {
    return _localDataSource.saveDocument(document);
  }

  @override
  Future<void> deleteDocument(String id) async {
    return _localDataSource.deleteDocument(id);
  }
}
