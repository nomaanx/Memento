import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/notes/data/repositories/note_repository.dart';
import 'package:memento/core/storage/storage_adapter.dart';
import 'package:memento/core/database/database_helper.dart';

class MockStorageAdapter implements StorageAdapter {
  final Map<String, List<Map<String, Object?>>> tables = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {}

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final list = tables[table] ?? [];
    if (where == 'id = ?' && whereArgs != null && whereArgs.isNotEmpty) {
      return list.where((r) => r['id'] == whereArgs.first).toList();
    }
    if (where == 'userId = ?' && whereArgs != null && whereArgs.isNotEmpty) {
      return list.where((r) => r['userId'] == whereArgs.first).toList();
    }
    return list;
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values) async {
    tables.putIfAbsent(table, () => []).add(Map<String, Object?>.from(values));
    return 1;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final list = tables[table] ?? [];
    int count = 0;
    for (int i = 0; i < list.length; i++) {
      if (where == 'id = ?' && whereArgs != null && whereArgs.isNotEmpty) {
        if (list[i]['id'] == whereArgs.first) {
          list[i] = {...list[i], ...values};
          count++;
        }
      }
    }
    return count;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final list = tables[table] ?? [];
    final before = list.length;
    if (where == 'id = ?' && whereArgs != null && whereArgs.isNotEmpty) {
      list.removeWhere((r) => r['id'] == whereArgs.first);
    }
    return before - list.length;
  }
}

class TestDatabaseHelper implements DatabaseHelper {
  final StorageAdapter _storage;
  TestDatabaseHelper(this._storage);

  @override
  Future<StorageAdapter> get database async => _storage;
}

void main() {
  group('NoteRepository Metadata Preservation Tests', () {
    late MockStorageAdapter storage;
    late NoteRepository repo;

    setUp(() {
      storage = MockStorageAdapter();
      repo = NoteRepository(TestDatabaseHelper(storage));
    });

    test('updateNote preserves projectId, category, and tags correctly', () async {
      final now = DateTime.now();
      final initialNote = Note(
        id: 'n-1',
        title: 'Initial Title',
        content: 'Initial Content',
        projectId: 'proj-123',
        category: 'Research',
        tags: 'flutter, university, architecture',
        pinned: true,
        createdAt: now,
        updatedAt: now,
        userId: 'user-1',
      );

      // Create note
      await repo.createNote(initialNote);

      // Verify initial storage
      final storedNotes = await repo.getNotes('user-1');
      expect(storedNotes.length, 1);
      expect(storedNotes.first.projectId, 'proj-123');
      expect(storedNotes.first.category, 'Research');
      expect(storedNotes.first.tags, 'flutter, university, architecture');

      // Update only title and content
      final updatedNote = initialNote.copyWith(
        title: 'Updated Title',
        content: 'Updated Content Body',
        updatedAt: DateTime.now(),
      );

      await repo.updateNote(updatedNote);

      // Verify that projectId, category, and tags are preserved after update
      final afterUpdate = await repo.getNoteById('n-1');
      expect(afterUpdate, isNotNull);
      expect(afterUpdate!.title, 'Updated Title');
      expect(afterUpdate.content, 'Updated Content Body');
      expect(afterUpdate.projectId, 'proj-123', reason: 'projectId must not be dropped');
      expect(afterUpdate.category, 'Research', reason: 'category must not be dropped');
      expect(afterUpdate.tags, 'flutter, university, architecture', reason: 'tags must not be dropped');
      expect(afterUpdate.pinned, true);
    });
  });
}
