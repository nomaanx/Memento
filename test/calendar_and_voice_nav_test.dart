import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/layout/navigation_items.dart';
import 'package:memento/features/calendar/domain/entities/calendar_event.dart';
import 'package:memento/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:memento/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/presentation/providers/task_provider.dart';
import 'package:memento/features/voice_agent/presentation/screens/voice_agent_screen.dart';

class FakeCalendarEventsNotifier extends CalendarEventsNotifier {
  @override
  Future<List<CalendarEvent>> build() async => const [];
}

class FakeTasksNotifier extends TasksNotifier {
  @override
  Future<List<AppTask>> build() async => const [];
}

void main() {
  test('Voice AI is registered in appNavigationItems', () {
    expect(
      appNavigationItems.any((item) => item.route == '/voice-agent'),
      isTrue,
    );
  });

  testWidgets('CalendarScreen renders at 360x800 inside material_ui MaterialApp with zero exceptions', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calendarEventsProvider.overrideWith(() => FakeCalendarEventsNotifier()),
          tasksProvider.overrideWith(() => FakeTasksNotifier()),
        ],
        child: const MaterialApp(home: CalendarScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VoiceAgentScreen renders at 360x800 without RenderFlex overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: VoiceAgentScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VoiceAgentScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
