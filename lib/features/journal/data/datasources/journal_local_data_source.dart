import 'package:memento/core/database/database_helper.dart';
import '../../domain/entities/journal_entry.dart';

abstract class JournalLocalDataSource {
  Future<List<JournalEntry>> getEntries(String userId);
  Future<JournalEntry?> getEntryById(String id);
  Future<void> createEntry(JournalEntry entry);
  Future<void> updateEntry(JournalEntry entry);
  Future<void> deleteEntry(String id);
}

class JournalLocalDataSourceImpl implements JournalLocalDataSource {
  final DatabaseHelper _dbHelper;

  JournalLocalDataSourceImpl(this._dbHelper);

  @override
  Future<List<JournalEntry>> getEntries(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'journal_entries',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'date DESC, createdAt DESC',
    );
    return maps.map((m) => JournalEntry.fromMap(m)).toList();
  }

  @override
  Future<JournalEntry?> getEntryById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'journal_entries',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return JournalEntry.fromMap(maps.first);
  }

  @override
  Future<void> createEntry(JournalEntry entry) async {
    final db = await _dbHelper.database;
    await db.insert('journal_entries', entry.toMap());
  }

  @override
  Future<void> updateEntry(JournalEntry entry) async {
    final db = await _dbHelper.database;
    await db.update(
      'journal_entries',
      {
        'title': entry.title,
        'content': entry.content,
        'date': entry.date.millisecondsSinceEpoch,
        'mood': entry.mood,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  @override
  Future<void> deleteEntry(String id) async {
    final db = await _dbHelper.database;
    await db.delete('journal_entries', where: 'id = ?', whereArgs: [id]);
  }
}
