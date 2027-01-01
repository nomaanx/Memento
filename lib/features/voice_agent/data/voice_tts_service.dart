import 'package:flutter/services.dart';

/// Result of a speaker diagnostic test.
class SpeakerDiagnosticResult {
  final bool success;
  final String message;
  final int voiceCount;

  const SpeakerDiagnosticResult({
    required this.success,
    required this.message,
    this.voiceCount = 0,
  });
}

/// Real Android Text-to-Speech service backed by `AmbroseVoiceChannel`.
class VoiceTtsService {
  static const MethodChannel _channel =
      MethodChannel('com.memento.memento/ambrose_voice');

  bool speakerEnabled;
  double speechRate; // 0.5 .. 2.0 (default 1.0)
  double pitch; // 0.5 .. 2.0 (default 1.0)
  double volume; // 0.0 .. 1.0 (default 1.0)
  String languageTag; // e.g., 'en-IN', 'hi-IN', 'gu-IN'
  bool isSpeaking = false;
  bool isInitialized = false;
  String? lastError;

  VoiceTtsService({
    this.speakerEnabled = true,
    this.speechRate = 1.0,
    this.pitch = 1.0,
    this.volume = 1.0,
    this.languageTag = 'en-IN',
  });

  /// Strips markdown, URLs, and raw symbols so TTS sounds natural.
  static String formatForSpeech(String rawText) {
    return rawText
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'[*_`#>\[\]]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<bool> initialize() async {
    try {
      final ok = await _channel.invokeMethod<bool>('initTts') ?? false;
      isInitialized = ok;
      if (ok) {
        await applyConfig();
      }
      return ok;
    } on MissingPluginException {
      // Unit test environment without Android platform channel.
      isInitialized = false;
      return false;
    } catch (e) {
      lastError = e.toString();
      isInitialized = false;
      return false;
    }
  }

  Future<void> applyConfig() async {
    try {
      await _channel.invokeMethod('setTtsConfig', {
        'rate': speechRate,
        'pitch': pitch,
        'volume': volume,
        'language': languageTag,
      });
    } catch (_) {}
  }

  Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isTtsAvailable') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, String>>> getAvailableVoices() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getAvailableVoices');
      if (raw == null) return [];
      return raw
          .whereType<Map>()
          .map((m) => {
                'name': m['name']?.toString() ?? '',
                'locale': m['locale']?.toString() ?? '',
              })
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> speak(String rawText, {bool queue = false}) async {
    if (!speakerEnabled) return;
    final clean = formatForSpeech(rawText);
    if (clean.isEmpty) return;

    isSpeaking = true;
    lastError = null;
    try {
      await _channel.invokeMethod<bool>('speak', {
        'text': clean,
        'queue': queue,
      });
    } on MissingPluginException {
      // No-op in unit tests without platform channel.
    } catch (e) {
      lastError = e.toString();
    } finally {
      isSpeaking = false;
    }
  }

  /// Runs a full speaker diagnostic: init -> voices -> config -> speak test sentence.
  Future<SpeakerDiagnosticResult> runSpeakerDiagnostic() async {
    const testSentence = 'Hello Nomaan. Ambrose is online and ready.';
    try {
      final initOk = await initialize();
      if (!initOk) {
        return SpeakerDiagnosticResult(
          success: false,
          message: lastError ?? 'TTS engine failed to initialize.',
        );
      }
      final voices = await getAvailableVoices();
      await applyConfig();
      isSpeaking = true;
      final spoken = await _channel.invokeMethod<bool>('speak', {
            'text': testSentence,
            'queue': false,
          }) ??
          false;
      isSpeaking = false;
      if (!spoken) {
        return SpeakerDiagnosticResult(
          success: false,
          message: 'TTS engine did not confirm speech completion.',
          voiceCount: voices.length,
        );
      }
      return SpeakerDiagnosticResult(
        success: true,
        message: 'Speaker verified (${voices.length} voices available, $languageTag).',
        voiceCount: voices.length,
      );
    } catch (e) {
      isSpeaking = false;
      return SpeakerDiagnosticResult(
        success: false,
        message: 'Speaker test failed: $e',
      );
    }
  }

  void toggleSpeaker() {
    speakerEnabled = !speakerEnabled;
    if (!speakerEnabled) {
      stop();
    }
  }

  Future<void> stop() async {
    isSpeaking = false;
    try {
      await _channel.invokeMethod('stopSpeaking');
    } catch (_) {}
  }
}
