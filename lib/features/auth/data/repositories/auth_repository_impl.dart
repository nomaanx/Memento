import 'package:flutter/foundation.dart';
import 'package:memento/features/auth/domain/entities/auth_user.dart';
import 'package:memento/features/auth/domain/entities/user_profile.dart';
import 'package:memento/features/auth/domain/repositories/auth_repository.dart';
import 'package:memento/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:memento/features/auth/data/datasources/auth_local_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;

  AuthRepositoryImpl(this._remoteDataSource, this._localDataSource);

  @override
  Stream<AuthUser?> get authStateChanges => _remoteDataSource.authStateChanges;

  @override
  AuthUser? get currentUser => _remoteDataSource.currentUser;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _remoteDataSource.signInWithEmail(email: email, password: password);
    final user = _remoteDataSource.currentUser;
    if (user != null) {
      await _syncProfile(user.uid);
    }
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _remoteDataSource.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
    );
    final user = _remoteDataSource.currentUser;
    if (user != null) {
      await _syncProfile(user.uid);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    await _remoteDataSource.signInWithGoogle();
    final user = _remoteDataSource.currentUser;
    if (user != null) {
      await _syncProfile(user.uid);
    }
  }

  @override
  Future<void> signOut() async {
    await _remoteDataSource.signOut();
    await _localDataSource.clearUserProfile();
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _remoteDataSource.sendPasswordResetEmail(email);
  }

  @override
  Future<void> sendEmailVerification() async {
    await _remoteDataSource.sendEmailVerification();
  }

  @override
  Future<void> reloadUser() async {
    await _remoteDataSource.reloadUser();
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final remoteProfile = await _remoteDataSource.getUserProfile(uid);
      if (remoteProfile != null) {
        await _localDataSource.saveUserProfile(remoteProfile);
        return remoteProfile;
      }
    } catch (e) {
      debugPrint('[AUTH_DIAGNOSTIC] getUserProfile remote fetch error: $e');
    }
    return _localDataSource.getUserProfile(uid);
  }

  @override
  Future<void> updateProfile(String displayName) async {
    await _remoteDataSource.updateProfile(displayName);
    final user = _remoteDataSource.currentUser;
    if (user != null) {
      await _syncProfile(user.uid);
    }
  }

  Future<void> _syncProfile(String uid) async {
    try {
      final profile = await _remoteDataSource.getUserProfile(uid);
      if (profile != null) {
        await _localDataSource.saveUserProfile(profile);
      } else {
        final currentUser = _remoteDataSource.currentUser;
        if (currentUser != null) {
          final localProfile = await _localDataSource.getUserProfile(uid);
          if (localProfile == null) {
            final fallback = UserProfile(
              uid: uid,
              displayName: currentUser.displayName,
              email: currentUser.email,
              photoUrl: currentUser.photoUrl,
              authProvider: currentUser.authProvider,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            await _localDataSource.saveUserProfile(fallback);
          }
        }
      }
    } catch (e) {
      debugPrint('[AUTH_DIAGNOSTIC] _syncProfile non-fatal error: $e');
      try {
        final currentUser = _remoteDataSource.currentUser;
        if (currentUser != null) {
          final localProfile = await _localDataSource.getUserProfile(uid);
          if (localProfile == null) {
            final fallback = UserProfile(
              uid: uid,
              displayName: currentUser.displayName,
              email: currentUser.email,
              photoUrl: currentUser.photoUrl,
              authProvider: currentUser.authProvider,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            await _localDataSource.saveUserProfile(fallback);
          }
        }
      } catch (fallbackError) {
        debugPrint('[AUTH_DIAGNOSTIC] _syncProfile local fallback error: $fallbackError');
      }
    }
  }
}
