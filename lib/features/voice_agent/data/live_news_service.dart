import 'package:dio/dio.dart';
import 'package:xml/xml.dart';
import 'package:memento/features/voice_agent/domain/voice_message.dart';

class LiveNewsResult {
  final List<VoiceNewsSource> items;
  final String? errorMessage;

  const LiveNewsResult({this.items = const [], this.errorMessage});
}

class LiveNewsService {
  static const Duration _timeout = Duration(seconds: 5);
  final Dio _dio;

  LiveNewsService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: _timeout,
                receiveTimeout: _timeout,
              ),
            );

  /// Fetches real live news from Google News RSS. Never fabricates headlines.
  Future<LiveNewsResult> fetchGoogleNewsRss(String query) async {
    try {
      final encoded = Uri.encodeQueryComponent(query);
      final url =
          'https://news.google.com/rss/search?q=$encoded&hl=en-IN&gl=IN&ceid=IN:en';
      final res = await _dio.get<String>(url);
      final items = parseRssXml(res.data ?? '');
      return LiveNewsResult(items: items.take(15).toList());
    } catch (_) {
      return const LiveNewsResult(
        errorMessage:
            'I couldn\'t reach live news right now — check your internet connection.',
      );
    }
  }

  static List<VoiceNewsSource> parseRssXml(String xmlString) {
    if (xmlString.trim().isEmpty) return const [];
    final doc = XmlDocument.parse(xmlString);
    final results = <VoiceNewsSource>[];
    for (final item in doc.findAllElements('item')) {
      final title = item.getElement('title')?.innerText.trim() ?? '';
      final link = item.getElement('link')?.innerText.trim() ?? '';
      final source = item.getElement('source')?.innerText.trim() ?? 'News';
      final pubDate = item.getElement('pubDate')?.innerText.trim() ?? '';
      if (title.isNotEmpty) {
        results.add(
          VoiceNewsSource(
            title: title,
            source: source,
            url: link,
            publishedAt: pubDate,
          ),
        );
      }
    }
    return results;
  }

  /// Fetches trending GitHub AI repositories created in the last 30 days.
  Future<LiveNewsResult> fetchTrendingGitHubAi({DateTime? now}) async {
    try {
      final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 30));
      final dateStr =
          '${cutoff.year}-${cutoff.month.toString().padLeft(2, '0')}-${cutoff.day.toString().padLeft(2, '0')}';
      final url =
          'https://api.github.com/search/repositories?q=AI+agent+created:>$dateStr&sort=stars&order=desc&per_page=8';
      final res = await _dio.get<Map<String, dynamic>>(url);
      final raw = (res.data?['items'] as List<dynamic>?) ?? const [];
      final items = raw.take(15).map((e) {
        final m = e as Map<String, dynamic>;
        return VoiceNewsSource(
          title: m['full_name'] as String? ?? 'Repo',
          source: 'GitHub ★${m['stargazers_count'] ?? 0}',
          url: m['html_url'] as String? ?? '',
        );
      }).toList();
      return LiveNewsResult(items: items);
    } catch (_) {
      return const LiveNewsResult(
        errorMessage:
            'I couldn\'t reach GitHub right now — check your internet connection.',
      );
    }
  }
}
