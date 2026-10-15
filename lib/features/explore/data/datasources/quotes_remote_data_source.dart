import 'package:dio/dio.dart';
import '../../domain/entities/quote.dart';

abstract class QuotesRemoteDataSource {
  Future<List<Quote>> fetchQuotes({int limit = 20});
}

class QuotesRemoteDataSourceImpl implements QuotesRemoteDataSource {
  final Dio _dio;

  QuotesRemoteDataSourceImpl(this._dio);

  @override
  Future<List<Quote>> fetchQuotes({int limit = 20}) async {
    try {
      final response = await _dio.get(
        'https://dummyjson.com/quotes',
        queryParameters: {'limit': limit},
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data is Map<String, dynamic> && data['quotes'] is List) {
          final List quotesList = data['quotes'] as List;
          return quotesList.map((item) => Quote.fromJson(item as Map<String, dynamic>)).toList();
        }
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Invalid response format from quotes server',
      );
    } catch (e) {
      rethrow;
    }
  }
}
