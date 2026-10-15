import 'package:memento/core/database/database_helper.dart';
import '../../domain/entities/calendar_event.dart';

abstract class CalendarLocalDataSource {
  Future<List<CalendarEvent>> getEvents(String userId);
  Future<CalendarEvent?> getEventById(String id);
  Future<void> createEvent(CalendarEvent event);
  Future<void> updateEvent(CalendarEvent event);
  Future<void> deleteEvent(String id);
}

class CalendarLocalDataSourceImpl implements CalendarLocalDataSource {
  final DatabaseHelper _dbHelper;

  CalendarLocalDataSourceImpl(this._dbHelper);

  @override
  Future<List<CalendarEvent>> getEvents(String userId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'events',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'startTime ASC',
    );
    return maps.map((m) => CalendarEvent.fromMap(m)).toList();
  }

  @override
  Future<CalendarEvent?> getEventById(String id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'events',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return CalendarEvent.fromMap(maps.first);
  }

  @override
  Future<void> createEvent(CalendarEvent event) async {
    final db = await _dbHelper.database;
    await db.insert('events', event.toMap());
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    final db = await _dbHelper.database;
    await db.update(
      'events',
      {
        'title': event.title,
        'description': event.description,
        'startTime': event.startTime.millisecondsSinceEpoch,
        'endTime': event.endTime?.millisecondsSinceEpoch,
        'isAllDay': event.isAllDay ? 1 : 0,
        'location': event.location,
        'taskId': event.taskId,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  @override
  Future<void> deleteEvent(String id) async {
    final db = await _dbHelper.database;
    await db.delete('events', where: 'id = ?', whereArgs: [id]);
  }
}
