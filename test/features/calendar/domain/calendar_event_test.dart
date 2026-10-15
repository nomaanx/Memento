import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';

void main() {
  group('CalendarEvent Entity Tests', () {
    test('Serializes to map and deserializes correctly', () {
      final now = DateTime.now();
      final event = CalendarEvent(
        id: 'ev-1',
        title: 'Project Viva Presentation',
        description: 'Demonstrate Memento project to university evaluator',
        startTime: now,
        endTime: now.add(const Duration(hours: 1)),
        isAllDay: false,
        location: 'Lab 302',
        taskId: 't-123',
        createdAt: now,
        updatedAt: now,
        userId: 'student1',
      );

      final map = event.toMap();
      final fromMap = CalendarEvent.fromMap(map);

      expect(fromMap.id, event.id);
      expect(fromMap.title, event.title);
      expect(fromMap.description, event.description);
      expect(fromMap.isAllDay, event.isAllDay);
      expect(fromMap.location, event.location);
      expect(fromMap.taskId, event.taskId);
      expect(fromMap.userId, event.userId);
    });

    test('Handles all day flag serialization properly', () {
      final now = DateTime.now();
      final allDayEvent = CalendarEvent(
        id: 'ev-2',
        title: 'Holiday',
        startTime: now,
        isAllDay: true,
        createdAt: now,
        updatedAt: now,
        userId: 'student1',
      );

      final map = allDayEvent.toMap();
      expect(map['isAllDay'], 1);

      final fromMap = CalendarEvent.fromMap(map);
      expect(fromMap.isAllDay, true);
    });
  });
}
