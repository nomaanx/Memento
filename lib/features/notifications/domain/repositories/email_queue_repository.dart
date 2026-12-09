import 'package:memento/features/notifications/domain/entities/email_delivery_request.dart';

abstract class EmailQueueRepository {
  Future<void> enqueueEmail({
    required String userId,
    required EmailDeliveryRequest request,
  });

  Future<List<EmailDeliveryRequest>> getRecentDeliveries(String userId, {int limit = 10});

  Stream<EmailDeliveryStatus> watchDeliveryStatus(String requestId);
}
