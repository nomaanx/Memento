import 'package:memento/features/voice_agent/domain/voice_intent.dart';

class VoiceBrainService {
  VoiceBrainService._();

  static VoiceIntent classifyIntent(String input) {
    final lower = input.trim().toLowerCase();
    if (lower == 'stop' ||
        lower == 'quiet' ||
        lower.contains('stop speaking')) {
      return VoiceIntent.stopSpeaking;
    }
    if (lower.contains('github') || lower.contains('trending repo')) {
      return VoiceIntent.githubBriefing;
    }
    if (lower.contains('news') ||
        lower.contains('headline') ||
        lower.contains('funding')) {
      return VoiceIntent.newsBriefing;
    }
    if (lower.contains('status') ||
        lower.contains('pace') ||
        lower.contains('1m')) {
      return VoiceIntent.queryStatus;
    }
    if (lower.contains('schedule') ||
        lower.contains('today') ||
        lower.contains('due')) {
      return VoiceIntent.querySchedule;
    }
    if (lower.contains('log ') ||
        lower.contains('prayed') ||
        lower.contains('fajr') ||
        lower.contains('quran')) {
      return VoiceIntent.logRoutine;
    }
    if (lower.contains('create task') ||
        lower.contains('add task') ||
        lower.contains('remind me') ||
        lower.contains('turn that into a task')) {
      return VoiceIntent.createTask;
    }
    if (lower.contains('note') || lower.contains('save idea')) {
      return VoiceIntent.createNote;
    }
    if (lower.contains('decision') || lower.contains('pre-mortem')) {
      return VoiceIntent.logDecision;
    }
    if (lower.contains('work on') ||
        lower.contains('advice') ||
        lower.contains('prioritize')) {
      return VoiceIntent.generalAdvice;
    }
    return VoiceIntent.unknown;
  }

  static bool isWriteIntent(VoiceIntent intent) {
    return intent == VoiceIntent.createTask ||
        intent == VoiceIntent.logRoutine ||
        intent == VoiceIntent.createNote ||
        intent == VoiceIntent.logDecision ||
        intent == VoiceIntent.completeWithProof;
  }
}
