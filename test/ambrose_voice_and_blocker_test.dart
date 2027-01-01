import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/voice_agent/data/device_action_service.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
import 'package:memento/features/voice_agent/data/voice_stt_service.dart';
import 'package:memento/features/voice_agent/data/voice_tts_service.dart';
import 'package:memento/features/voice_agent/domain/voice_intent.dart';

void main() {
  group('VoiceBrainService.parseCommand', () {
    test('extracts target app for openApp', () {
      final parsed = VoiceBrainService.parseCommand('Ambrose, open Instagram.');
      expect(parsed.intent, VoiceIntent.openApp);
      expect(parsed.targetApp, 'instagram');
    });

    test('extracts contact and message for WhatsApp', () {
      final parsed = VoiceBrainService.parseCommand(
        "Ambrose, message SignalFoundry that I'll be available at 5 PM.",
      );
      expect(parsed.intent, VoiceIntent.whatsappMessage);
      expect(parsed.contactName, 'SignalFoundry');
      expect(parsed.messageText, "I'll be available at 5 PM.");
      expect(parsed.requiresConfirmation, isTrue);
    });

    test('uses contextual follow-up app when omitted', () {
      final parsed = VoiceBrainService.parseCommand(
        'Message SignalFoundry',
        lastAppContext: 'whatsapp',
      );
      expect(parsed.intent, VoiceIntent.whatsappMessage);
      expect(parsed.targetApp, 'whatsapp');
      expect(parsed.contactName, 'SignalFoundry');
    });

    test('extracts duration in minutes for unlockApp', () {
      final parsed = VoiceBrainService.parseCommand(
        'Unlock Instagram for five minutes.',
      );
      expect(parsed.intent, VoiceIntent.unlockApp);
      expect(parsed.targetApp, 'instagram');
      expect(parsed.durationMinutes, 5);
    });

    test('classifies app usage query', () {
      final parsed = VoiceBrainService.parseCommand(
        'How much time have I spent on Instagram today?',
      );
      expect(parsed.intent, VoiceIntent.checkAppUsage);
      expect(parsed.targetApp, 'instagram');
    });
  });

  group('VoiceTtsService & VoiceSttService', () {
    test('formatForSpeech strips markdown and URLs', () {
      expect(
        VoiceTtsService.formatForSpeech('**Hello** https://example.com #world'),
        'Hello world',
      );
    });

    test('VoiceSttService initializes in non-listening state', () {
      final stt = VoiceSttService();
      expect(stt.isListening, isFalse);
      stt.dispose();
    });

    test('DeviceActionService.buildWhatsAppUri encodes cleanly', () {
      final uri = DeviceActionService.buildWhatsAppUri(
        phoneNumberWithCountryCode: '+91 98765 43210',
        message: 'Hello Nomaan',
      );
      expect(uri.toString(), 'https://wa.me/919876543210?text=Hello%20Nomaan');
    });
  });
}
