/// Formats assistant responses for natural spoken output and tracks speaker state.
class VoiceTtsService {
  bool speakerEnabled;
  double speechRate; // 0.9, 1.0, 1.15, 1.3
  bool isSpeaking = false;

  VoiceTtsService({
    this.speakerEnabled = true,
    this.speechRate = 1.0,
  });

  /// Strips markdown, URLs, and raw symbols so TTS sounds natural.
  static String formatForSpeech(String rawText) {
    var text = rawText
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'[*_`#>\[\]]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return text;
  }

  void toggleSpeaker() {
    speakerEnabled = !speakerEnabled;
    if (!speakerEnabled) {
      isSpeaking = false;
    }
  }

  void stop() {
    isSpeaking = false;
  }
}
