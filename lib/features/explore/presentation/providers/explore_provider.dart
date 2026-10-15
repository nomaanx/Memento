import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/network/dio_client.dart';
import '../../domain/entities/quote.dart';
import '../../data/datasources/quotes_remote_data_source.dart';
import '../../data/repositories/explore_repository_impl.dart';

final quotesRemoteDataSourceProvider = Provider<QuotesRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return QuotesRemoteDataSourceImpl(dio);
});

final exploreRepositoryProvider = Provider<ExploreRepository>((ref) {
  final remote = ref.watch(quotesRemoteDataSourceProvider);
  return ExploreRepositoryImpl(remote);
});

final exploreQuotesProvider =
    AsyncNotifierProvider<ExploreQuotesNotifier, List<Quote>>(
  ExploreQuotesNotifier.new,
);

class ExploreQuotesNotifier extends AsyncNotifier<List<Quote>> {
  ExploreRepository get _repository => ref.read(exploreRepositoryProvider);

  @override
  FutureOr<List<Quote>> build() async {
    return _repository.getInspirationQuotes();
  }

  Future<void> refreshQuotes() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getInspirationQuotes());
  }
}
