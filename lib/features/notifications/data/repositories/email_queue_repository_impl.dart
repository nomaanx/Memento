import 'package:memento/features/notifications/domain/entities/email_delivery_request.dart';
import 'package:memento/features/notifications/domain/repositories/email_queue_repository.dart';
import 'package:memento/features/notifications/data/datasources/email_queue_remote_data_source.dart';

class EmailQueueRepositoryImpl implements EmailQueueRepository {
  final EmailQueueRemoteDataSource _remoteDataSource;

  EmailQueueRepositoryImpl(this._remoteDataSource);

  @override
  Future<void> enqueueEmail({
    required String userId,
    required EmailDeliveryRequest request,
  }) async {
    return _remoteDataSource.enqueueEmail(
      userId: userId,
      request: request,
    );
  }

  @override
  Future<List<EmailDeliveryRequest>> getRecentDeliveries(String userId, {int limit = 10}) async {
    return _remoteDataSource.getRecentDeliveries(userId, limit: limit);
  }

  @override
  Stream<EmailDeliveryStatus> watchDeliveryStatus(String requestId) {
    return _remoteDataSource.watchDeliveryStatus(requestId);
  }
}
