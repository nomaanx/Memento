import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memento/features/focus/domain/mandatory_focus_protocol.dart';
import 'package:memento/features/permissions/presentation/screens/permission_setup_screen.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
import 'package:memento/features/voice_agent/domain/voice_intent.dart';

void main() {
  group('VoiceBrainService.classifyIntent', () {
    test('classifies setAlarm', () {
      expect(
        VoiceBrainService.classifyIntent('Set an alarm for 6:30 AM'),
        VoiceIntent.setAlarm,
      );
    });

    test('classifies googleSearch', () {
      expect(
        VoiceBrainService.classifyIntent('Search Google for Flutter 3.47'),
        VoiceIntent.googleSearch,
      );
    });

    test('classifies startFocus', () {
      expect(
        VoiceBrainService.classifyIntent('Start focus session now'),
        VoiceIntent.startFocus,
      );
    });

    test('classifies whatsappMessage', () {
      expect(
        VoiceBrainService.classifyIntent('Send WhatsApp message to Ali'),
        VoiceIntent.whatsappMessage,
      );
    });

    test('classifies instagramStory', () {
      expect(
        VoiceBrainService.classifyIntent('Post Instagram story'),
        VoiceIntent.instagramStory,
      );
    });

    test('classifies dailyBriefing', () {
      expect(
        VoiceBrainService.classifyIntent('Give me my daily briefing'),
        VoiceIntent.dailyBriefing,
      );
    });

    test('classifies newsBriefing', () {
      expect(
        VoiceBrainService.classifyIntent('Read the latest news'),
        VoiceIntent.newsBriefing,
      );
    });

    test('classifies stopSpeaking', () {
      expect(
        VoiceBrainService.classifyIntent('Stop speaking'),
        VoiceIntent.stopSpeaking,
      );
    });
  });

  group('MandatoryFocusProtocol', () {
    test('advances 60m SignalFoundry -> 5m Break -> 60m Products -> Completed', () {
      var protocol = const MandatoryFocusProtocol();
      expect(protocol.phase, FocusProtocolPhase.signalFoundry);
      expect(protocol.completedHours, 0);

      protocol = protocol.advance();
      expect(protocol.phase, FocusProtocolPhase.shortBreak);
      expect(protocol.completedHours, 0);

      protocol = protocol.advance();
      expect(protocol.phase, FocusProtocolPhase.products);
      expect(protocol.completedHours, 1);

      protocol = protocol.advance();
      expect(protocol.phase, FocusProtocolPhase.completed);
      expect(protocol.completedHours, 2);
    });
  });

  testWidgets('PermissionSetupScreen renders without exceptions', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: PermissionSetupScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(PermissionSetupScreen), findsOneWidget);
  });
}
