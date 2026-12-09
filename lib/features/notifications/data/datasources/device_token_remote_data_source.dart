import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

abstract class DeviceTokenRemoteDataSource {
  Future<void> registerDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? deviceModel,
  });

  Future<void> unregisterDeviceToken({
    required String userId,
    required String token,
  });

  Future<void> clearAllUserTokens(String userId);
}

class DeviceTokenRemoteDataSourceImpl implements DeviceTokenRemoteDataSource {
  final FirebaseFirestore _firestore;

  DeviceTokenRemoteDataSourceImpl(this._firestore);

  String _tokenDocId(String token) {
    // Generate a clean, stable document ID using standard base64Url encoding
    final encoded = base64Url.encode(utf8.encode(token)).replaceAll('=', '');
    // Firestore doc IDs max 1500 bytes; take first 100 chars if long
    return encoded.length > 100 ? encoded.substring(0, 100) : encoded;
  }

  CollectionReference<Map<String, dynamic>> _devicesCollection(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('devices');
  }

  @override
  Future<void> registerDeviceToken({
    required String userId,
    required String token,
    required String platform,
    String? deviceModel,
  }) async {
    try {
      final docId = _tokenDocId(token);
      await _devicesCollection(userId).doc(docId).set({
        'fcmToken': token,
        'platform': platform,
        'deviceModel': deviceModel ?? 'Unknown Device',
        'updatedAt': FieldValue.serverTimestamp(),
        'active': true,
      }, SetOptions(merge: true));
      debugPrint('[NOTIFICATION] FCM token registered for user: $userId (doc: $docId)');
    } catch (e) {
      debugPrint('[NOTIFICATION] FCM token registration non-fatal error: $e');
    }
  }

  @override
  Future<void> unregisterDeviceToken({
    required String userId,
    required String token,
  }) async {
    try {
      final docId = _tokenDocId(token);
      await _devicesCollection(userId).doc(docId).delete();
      debugPrint('[NOTIFICATION] FCM token unregistered for user: $userId (doc: $docId)');
    } catch (e) {
      debugPrint('[NOTIFICATION] FCM token unregister non-fatal error: $e');
    }
  }

  @override
  Future<void> clearAllUserTokens(String userId) async {
    try {
      final snapshot = await _devicesCollection(userId).get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
      debugPrint('[NOTIFICATION] All device tokens cleared for user: $userId');
    } catch (e) {
      debugPrint('[NOTIFICATION] Clear all device tokens non-fatal error: $e');
    }
  }
}
