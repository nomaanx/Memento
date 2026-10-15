import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/repositories/calendar_repository.dart';
import '../../data/datasources/calendar_local_data_source.dart';
import '../../data/repositories/calendar_repository_impl.dart';

final calendarLocalDataSourceProvider = Provider<CalendarLocalDataSource>((ref) {
  return CalendarLocalDataSourceImpl(DatabaseHelper.instance);
});

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  final localDataSource = ref.watch(calendarLocalDataSourceProvider);
  return CalendarRepositoryImpl(localDataSource);
});

final calendarEventsProvider =
    AsyncNotifierProvider<CalendarEventsNotifier, List<CalendarEvent>>(
  CalendarEventsNotifier.new,
);

class CalendarEventsNotifier extends AsyncNotifier<List<CalendarEvent>> {
  CalendarRepository get _repository => ref.read(calendarRepositoryProvider);
  String get _userId =>
      ref.read(authStateProvider.notifier).currentUser?.uid ?? '';

  @override
  FutureOr<List<CalendarEvent>> build() async {
    ref.watch(authStateProvider);
    if (_userId.isEmpty) return [];
    return _repository.getEvents(_userId);
  }

  Future<void> loadEvents() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getEvents(_userId));
  }

  Future<void> addEvent(CalendarEvent event) async {
    await _repository.createEvent(event);
    await loadEvents();
  }

  Future<void> updateEvent(CalendarEvent event) async {
    await _repository.updateEvent(event);
    await loadEvents();
  }

  Future<void> deleteEvent(String id) async {
    await _repository.deleteEvent(id);
    await loadEvents();
  }
}
