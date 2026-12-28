class VoiceNewsSource {
  final String title;
  final String source;
  final String url;
  final String publishedAt;

  const VoiceNewsSource({
    required this.title,
    required this.source,
    required this.url,
    this.publishedAt = '',
  });
}

class VoiceMessage {
  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final List<VoiceNewsSource> sources;
  final DateTime timestamp;
  final bool requiresConfirmation;

  const VoiceMessage({
    required this.id,
    required this.role,
    required this.text,
    this.sources = const [],
    required this.timestamp,
    this.requiresConfirmation = false,
  });
}
