import '../../domain/entities/calendar_event.dart';
import '../../domain/repositories/calendar_repository.dart';
import '../datasources/calendar_local_data_source.dart';

class CalendarRepositoryImpl implements CalendarRepository {
  final CalendarLocalDataSource _localDataSource;

  CalendarRepositoryImpl(this._localDataSource);

  @override
  Future<List<CalendarEvent>> getEvents(String userId) async {
    return _localDataSource.getEvents(userId);
  }

  @override
  Future<CalendarEvent?> getEventById(String id) async {
    return _localDataSource.getEventById(id);
  }

  @override
  Future<void> createEvent(CalendarEvent event) async {
    return _localDataSource.createEvent(event);
  }

  @override
  Future<void> updateEvent(CalendarEvent event) async {
    return _localDataSource.updateEvent(event);
  }

  @override
  Future<void> deleteEvent(String id) async {
    return _localDataSource.deleteEvent(id);
  }
}
