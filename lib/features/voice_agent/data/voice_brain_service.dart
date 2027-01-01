import 'package:memento/features/voice_agent/domain/voice_intent.dart';

/// Structured representation of a parsed voice command with extracted entities.
class ParsedVoiceCommand {
  final VoiceIntent intent;
  final String rawText;
  final String? targetApp;
  final int? durationMinutes;
  final String? contactName;
  final String? messageText;
  final String? captionText;
  final bool requiresConfirmation;

  const ParsedVoiceCommand({
    required this.intent,
    required this.rawText,
    this.targetApp,
    this.durationMinutes,
    this.contactName,
    this.messageText,
    this.captionText,
    this.requiresConfirmation = false,
  });
}

class VoiceBrainService {
  VoiceBrainService._();

  static VoiceIntent classifyIntent(String input) {
    final lower = input.trim().toLowerCase();
    if (lower == 'stop' ||
        lower == 'quiet' ||
        lower.contains('stop speaking')) {
      return VoiceIntent.stopSpeaking;
    }
    if (lower.contains('are you there') || lower == 'ambrose') {
      return VoiceIntent.pingAssistant;
    }
    if (lower.contains('set alarm') || lower.contains('alarm for')) {
      return VoiceIntent.setAlarm;
    }
    if (lower.contains('search google') || lower.contains('google for')) {
      return VoiceIntent.googleSearch;
    }
    if (lower.contains('start') && lower.contains('focus')) {
      return VoiceIntent.startFocus;
    }
    if (lower.contains('how much time') ||
        lower.contains('screen time') ||
        (lower.contains('spent on') && lower.contains('today'))) {
      return VoiceIntent.checkAppUsage;
    }
    if (lower.startsWith('unlock ') || lower.contains('unlock ')) {
      return VoiceIntent.unlockApp;
    }
    if (lower.startsWith('block ') || lower.contains('block ')) {
      return VoiceIntent.blockApp;
    }
    if (lower.contains('whatsapp') && lower.contains('message') ||
        lower.startsWith('message ') ||
        lower.contains('ambrose, message ')) {
      return VoiceIntent.whatsappMessage;
    }
    if (lower.contains('instagram') && lower.contains('story')) {
      return VoiceIntent.instagramStory;
    }
    if (lower.contains('instagram') &&
        (lower.contains('post') || lower.contains('publish') || lower.contains('reel'))) {
      return VoiceIntent.instagramPost;
    }
    if (lower.startsWith('open ') ||
        lower.contains('ambrose, open ') ||
        lower.startsWith('launch ')) {
      return VoiceIntent.openApp;
    }
    if (lower.contains('complete summary') ||
        lower.contains('tasks today') ||
        lower.contains('pending tasks') ||
        lower.contains('daily briefing')) {
      return VoiceIntent.dailyBriefing;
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

  /// Parses natural language into a structured command with entity extraction
  /// and contextual follow-up support (e.g. "Open WhatsApp" -> "Message SignalFoundry").
  static ParsedVoiceCommand parseCommand(
    String input, {
    String? lastAppContext,
  }) {
    final trimmed = input.trim();
    var intent = classifyIntent(trimmed);
    final lower = trimmed.toLowerCase();

    String? targetApp = _extractAppName(lower) ??
        (intent == VoiceIntent.whatsappMessage ? 'whatsapp' : null) ??
        (intent == VoiceIntent.instagramPost || intent == VoiceIntent.instagramStory
            ? 'instagram'
            : null);

    // Contextual follow-up: if user says "Message SignalFoundry" right after "Open WhatsApp"
    if (intent == VoiceIntent.whatsappMessage &&
        targetApp == null &&
        lastAppContext != null) {
      targetApp = lastAppContext;
    }

    final durationMinutes = _extractDurationMinutes(lower);
    String? contactName;
    String? messageText;

    if (intent == VoiceIntent.whatsappMessage) {
      final msgMatch = RegExp(
        r'(?:message|text|send to)\s+([a-zA-Z0-9_\s]+?)(?:\s+that\s+|\s*:\s*|$)(.*)',
        caseSensitive: false,
      ).firstMatch(trimmed);
      if (msgMatch != null) {
        contactName = msgMatch.group(1)?.trim();
        final body = msgMatch.group(2)?.trim();
        if (body != null && body.isNotEmpty) {
          messageText = body;
        }
      }
    }

    final requiresConfirm = intent == VoiceIntent.whatsappMessage ||
        intent == VoiceIntent.instagramPost ||
        intent == VoiceIntent.unlockApp;

    return ParsedVoiceCommand(
      intent: intent,
      rawText: trimmed,
      targetApp: targetApp,
      durationMinutes: durationMinutes,
      contactName: contactName,
      messageText: messageText,
      requiresConfirmation: requiresConfirm,
    );
  }

  static String? _extractAppName(String lower) {
    const knownApps = [
      'whatsapp',
      'instagram',
      'youtube',
      'calendar',
      'signaldesk',
      'memento',
      'chrome',
      'gmail',
      'spotify',
    ];
    for (final app in knownApps) {
      if (lower.contains(app)) return app;
    }
    final openMatch = RegExp(r'(?:open|launch|block|unlock)\s+([a-z0-9\s]+?)(?:\s+for\s+|$)')
        .firstMatch(lower);
    return openMatch?.group(1)?.trim();
  }

  static int? _extractDurationMinutes(String lower) {
    final numMatch = RegExp(r'(\d+)\s*(?:min|minute|minutes|m\b)').firstMatch(lower);
    if (numMatch != null) {
      return int.tryParse(numMatch.group(1)!);
    }
    const wordNumbers = {
      'one': 1,
      'two': 2,
      'three': 3,
      'five': 5,
      'ten': 10,
      'fifteen': 15,
      'twenty': 20,
      'thirty': 30,
      'forty five': 45,
      'sixty': 60,
    };
    for (final entry in wordNumbers.entries) {
      if (lower.contains('${entry.key} minute')) {
        return entry.value;
      }
    }
    return null;
  }

  static bool isWriteIntent(VoiceIntent intent) {
    return intent == VoiceIntent.createTask ||
        intent == VoiceIntent.logRoutine ||
        intent == VoiceIntent.createNote ||
        intent == VoiceIntent.logDecision ||
        intent == VoiceIntent.completeWithProof;
  }
}
