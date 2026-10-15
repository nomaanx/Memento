import '../entities/app_document.dart';

abstract class DocumentRepository {
  Future<List<AppDocument>> getDocuments(String userId);
  Future<AppDocument?> getDocumentById(String id);
  Future<void> saveDocument(AppDocument document);
  Future<void> deleteDocument(String id);
}
