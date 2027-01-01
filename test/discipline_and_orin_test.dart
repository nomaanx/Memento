import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/discipline/penalty_engine.dart';
import 'package:memento/features/voice_agent/data/device_action_service.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
import 'package:memento/features/voice_agent/domain/voice_intent.dart';

void main() {
  group('PenaltyEngine', () {
    test('45m base minus 5m per missed task, floored at 0, with 25h lock', () {
      final now = DateTime(2027, 1, 2, 14, 0);
      final budget = PenaltyEngine.computeBudget(
        missedCount: 2,
        usedMinutes: 35,
        now: now,
      );
      expect(budget.baseMinutes, 45);
      expect(budget.penaltyMinutes, 10);
      expect(budget.effectiveCapMinutes, 35);
      expect(budget.isLockedAt(now.add(const Duration(hours: 24))), isTrue);
      expect(budget.isLockedAt(now.add(const Duration(hours: 25, minutes: 1))), isFalse);

      final floored = PenaltyEngine.computeBudget(missedCount: 20, usedMinutes: 0, now: now);
      expect(floored.effectiveCapMinutes, 0);
    });

    test('excludes on_hold, excused, sleep, long_term_vision, deferred_separate', () {
      expect(PenaltyEngine.isPenaltyEligible(status: 'on_hold'), isFalse);
      expect(PenaltyEngine.isPenaltyEligible(status: 'excused'), isFalse);
      expect(PenaltyEngine.isPenaltyEligible(status: 'pending', category: 'sleep'), isFalse);
      expect(PenaltyEngine.isPenaltyEligible(status: 'pending', horizon: 'long_term_vision'), isFalse);
      expect(PenaltyEngine.isPenaltyEligible(status: 'pending', horizon: 'deferred_separate'), isFalse);
      expect(PenaltyEngine.isPenaltyEligible(status: 'pending'), isTrue);
    });
  });

  group('Ambrose VoiceBrainService & DeviceActionService', () {
    test('classifies daily briefing, WhatsApp message, Instagram story, and openApp', () {
      expect(
        VoiceBrainService.classifyIntent('Ambrose, give my complete summary for today'),
        VoiceIntent.dailyBriefing,
      );
      expect(
        VoiceBrainService.classifyIntent('Ambrose, open WhatsApp and message SignalFoundry saying Hi'),
        VoiceIntent.whatsappMessage,
      );
      expect(
        VoiceBrainService.classifyIntent('Ambrose, open Instagram and post a story with image.png'),
        VoiceIntent.instagramStory,
      );
      expect(
        VoiceBrainService.classifyIntent('Ambrose, open Instagram'),
        VoiceIntent.openApp,
      );
    });

    test('buildWhatsAppUri encodes phone and message cleanly', () {
      final uri = DeviceActionService.buildWhatsAppUri(
        phoneNumberWithCountryCode: '+91 98765-43210',
        message: 'Hi, following up on our proposal.',
      );
      expect(uri.toString(), contains('https://wa.me/919876543210?text='));
    });
  });
}
