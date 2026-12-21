import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:memento/features/signalos/domain/entities/signalos_models.dart';

class SignalOsClient {
  static const String defaultBaseUrl = 'http://127.0.0.1:8000';
  static const String _baseUrlKey = 'signalos_base_url';
  static const String _apiKeyKey = 'signalos_api_key';
  static const Duration _timeout = Duration(seconds: 5);

  final FlutterSecureStorage _secureStorage;
  final Dio _dio;

  SignalOsClient({
    FlutterSecureStorage? secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: _timeout,
                receiveTimeout: _timeout,
                sendTimeout: _timeout,
              ),
            );

  Future<String> getBaseUrl() async {
    try {
      final stored = await _secureStorage.read(key: _baseUrlKey);
      if (stored != null && stored.trim().isNotEmpty) {
        return stored.trim();
      }
    } catch (_) {}
    return defaultBaseUrl;
  }

  Future<String?> getApiKey() async {
    try {
      return await _secureStorage.read(key: _apiKeyKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSettings({
    required String baseUrl,
    String? apiKey,
  }) async {
    await _secureStorage.write(key: _baseUrlKey, value: baseUrl.trim());
    if (apiKey != null && apiKey.trim().isNotEmpty) {
      await _secureStorage.write(key: _apiKeyKey, value: apiKey.trim());
    } else {
      await _secureStorage.delete(key: _apiKeyKey);
    }
  }

  Future<Options> _authOptions({String? idempotencyKey}) async {
    final token = await getApiKey();
    final headers = <String, dynamic>{
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      'Idempotency-Key': ?idempotencyKey,
    };
    return Options(
      headers: headers,
      sendTimeout: _timeout,
      receiveTimeout: _timeout,
    );
  }

  Future<SignalOsPulse> fetchPulse() async {
    final baseUrl = await getBaseUrl();
    final response = await _dio.get<Map<String, dynamic>>(
      '$baseUrl/api/mobile/pulse',
      options: await _authOptions(),
    );
    return SignalOsPulse.fromJson(response.data ?? const {});
  }

  Future<void> postWithIdempotency({
    required String endpoint,
    required Map<String, dynamic> payload,
    required String idempotencyKey,
  }) async {
    final baseUrl = await getBaseUrl();
    await _dio.post<dynamic>(
      '$baseUrl$endpoint',
      data: payload,
      options: await _authOptions(idempotencyKey: idempotencyKey),
    );
  }

  Future<void> triggerLeadDiscovery({
    String? source,
    String? industry,
    int? minIcpScore,
  }) async {
    final baseUrl = await getBaseUrl();
    await _dio.post<dynamic>(
      '$baseUrl/api/mobile/leads/discover',
      data: {
        if (source != null && source != 'All') 'source': source,
        if (industry != null && industry.isNotEmpty) 'industry': industry,
        'min_icp_score': ?minIcpScore,
      },
      options: await _authOptions(),
    );
  }

  Future<void> registerDeviceToken(String fcmToken) async {
    final baseUrl = await getBaseUrl();
    await _dio.post<dynamic>(
      '$baseUrl/api/mobile/devices/register',
      data: {'token': fcmToken, 'platform': 'android'},
      options: await _authOptions(),
    );
  }
}
