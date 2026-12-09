import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:memento/features/notifications/domain/entities/notification_preferences.dart';

abstract class NotificationPreferencesRemoteDataSource {
  Future<NotificationPreferences?> getPreferences(String userId);
  Future<void> savePreferences(String userId, NotificationPreferences preferences);
  Stream<NotificationPreferences?> watchPreferences(String userId);
}

class NotificationPreferencesRemoteDataSourceImpl implements NotificationPreferencesRemoteDataSource {
  final FirebaseFirestore _firestore;

  NotificationPreferencesRemoteDataSourceImpl(this._firestore);

  DocumentReference<Map<String, dynamic>> _doc(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('notifications');
  }

  @override
  Future<NotificationPreferences?> getPreferences(String userId) async {
    try {
      final snapshot = await _doc(userId).get();
      if (!snapshot.exists || snapshot.data() == null) return null;
      return NotificationPreferences.fromJson(snapshot.data()!);
    } catch (e) {
      debugPrint('[NOTIFICATION] Remote getPreferences non-fatal error: $e');
      return null;
    }
  }

  @override
  Future<void> savePreferences(String userId, NotificationPreferences preferences) async {
    try {
      final data = preferences.toJson();
      data['updatedAt'] = DateTime.now().toIso8601String();
      await _doc(userId).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[NOTIFICATION] Remote savePreferences non-fatal error: $e');
    }
  }

  @override
  Stream<NotificationPreferences?> watchPreferences(String userId) {
    return _doc(userId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      try {
        return NotificationPreferences.fromJson(snapshot.data()!);
      } catch (_) {
        return null;
      }
    });
  }
}
