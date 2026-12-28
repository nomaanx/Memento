import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class GitHubCommitItem {
  final String sha;
  final String message;
  final String htmlUrl;

  const GitHubCommitItem({
    required this.sha,
    required this.message,
    required this.htmlUrl,
  });

  factory GitHubCommitItem.fromJson(Map<String, dynamic> json) {
    final commit = json['commit'] as Map<String, dynamic>? ?? const {};
    return GitHubCommitItem(
      sha: (json['sha'] as String? ?? '').substring(
        0,
        (json['sha'] as String? ?? '').length.clamp(0, 7),
      ),
      message: (commit['message'] as String? ?? '').split('\n').first,
      htmlUrl: json['html_url'] as String? ?? '',
    );
  }
}

class GitHubConnector {
  static const _patKey = 'github_pat';
  static const Duration _timeout = Duration(seconds: 5);

  final FlutterSecureStorage _secureStorage;
  final Dio _dio;

  GitHubConnector({
    FlutterSecureStorage? secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: _timeout,
                receiveTimeout: _timeout,
              ),
            );

  Future<List<GitHubCommitItem>> fetchLatestCommits({
    required String owner,
    required String repo,
  }) async {
    try {
      String? pat;
      try {
        pat = await _secureStorage.read(key: _patKey);
      } catch (_) {}

      final res = await _dio.get<List<dynamic>>(
        'https://api.github.com/repos/$owner/$repo/commits?per_page=10',
        options: Options(
          headers: {
            'Accept': 'application/vnd.github+json',
            if (pat != null && pat.isNotEmpty) 'Authorization': 'Bearer $pat',
          },
          receiveTimeout: _timeout,
        ),
      );
      return (res.data ?? const [])
          .map((e) => GitHubCommitItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
