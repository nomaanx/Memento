import 'package:memento/core/database/database_helper.dart';
import '../../domain/entities/app_document.dart';

abstract class DocumentLocalDataSource {
  Future<List<AppDocument>> getDocuments(String userId);
  Future<AppDocument?> getDocumentById(String id);
  Future<void> saveDocument(AppDocument document);
  Future<void> deleteDocument(String id);
}

class DocumentLocalDataSourceImpl implements DocumentLocalDataSource {
  final DatabaseHelper _dbHelper;

  DocumentLocalDataSourceImpl(this._dbHelper);

  @override
  Future<List<AppDocument>> getDocuments(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'documents',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );
    return maps.map((m) => AppDocument.fromMap(m)).toList();
  }

  @override
  Future<AppDocument?> getDocumentById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'documents',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return AppDocument.fromMap(maps.first);
  }

  @override
  Future<void> saveDocument(AppDocument document) async {
    final db = await _dbHelper.database;
    await db.insert('documents', document.toMap());
  }

  @override
  Future<void> deleteDocument(String id) async {
    final db = await _dbHelper.database;
    await db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }
}
