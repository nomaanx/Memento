import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:memento/features/notifications/domain/entities/email_delivery_request.dart';

abstract class EmailQueueRemoteDataSource {
  Future<void> enqueueEmail({
    required String userId,
    required EmailDeliveryRequest request,
  });

  Future<List<EmailDeliveryRequest>> getRecentDeliveries(String userId, {int limit = 10});

  Stream<EmailDeliveryStatus> watchDeliveryStatus(String requestId);
}

class EmailQueueRemoteDataSourceImpl implements EmailQueueRemoteDataSource {
  final FirebaseFirestore _firestore;

  EmailQueueRemoteDataSourceImpl(this._firestore);

  CollectionReference<Map<String, dynamic>> get _mailCollection =>
      _firestore.collection('mail');

  CollectionReference<Map<String, dynamic>> _userHistoryCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('email_history');

  @override
  Future<void> enqueueEmail({
    required String userId,
    required EmailDeliveryRequest request,
  }) async {
    try {
      final docData = request.toFirestoreDocument(userId);
      docData['createdAt'] = FieldValue.serverTimestamp();

      // Write to Trigger Email extension collection
      await _mailCollection.doc(request.id).set(docData);

      // Also record in user-scoped history collection for status tracking
      await _userHistoryCollection(userId).doc(request.id).set(docData, SetOptions(merge: true));

      debugPrint('[NOTIFICATION] Email enqueued successfully: id=${request.id}, to=${request.to}');
    } catch (e) {
      debugPrint('[NOTIFICATION] Enqueue email non-fatal error: $e');
      // If Trigger Email extension collection rules fail or offline, preserve locally/non-fatal
      rethrow;
    }
  }

  @override
  Future<List<EmailDeliveryRequest>> getRecentDeliveries(String userId, {int limit = 10}) async {
    try {
      final snapshot = await _userHistoryCollection(userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => EmailDeliveryRequest.fromFirestore(doc.id, doc.data()))
          .toList();
    } catch (e) {
      debugPrint('[NOTIFICATION] Get recent deliveries error: $e');
      return [];
    }
  }

  @override
  Stream<EmailDeliveryStatus> watchDeliveryStatus(String requestId) {
    return _mailCollection.doc(requestId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return EmailDeliveryStatus.queued;
      }
      final data = snapshot.data()!;
      if (data['delivery'] is Map) {
        final delivery = data['delivery'] as Map;
        final state = delivery['state']?.toString().toUpperCase();
        if (state == 'SUCCESS') return EmailDeliveryStatus.sent;
        if (state == 'ERROR') return EmailDeliveryStatus.failed;
        if (state == 'PROCESSING') return EmailDeliveryStatus.processing;
      }
      return EmailDeliveryStatus.queued;
    });
  }
}
