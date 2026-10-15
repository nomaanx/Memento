import '../../domain/entities/quote.dart';
import '../datasources/quotes_remote_data_source.dart';

abstract class ExploreRepository {
  Future<List<Quote>> getInspirationQuotes();
}

class ExploreRepositoryImpl implements ExploreRepository {
  final QuotesRemoteDataSource _remoteDataSource;

  ExploreRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Quote>> getInspirationQuotes() async {
    return _remoteDataSource.fetchQuotes();
  }
}
