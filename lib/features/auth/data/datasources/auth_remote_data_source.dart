import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:memento/features/auth/domain/entities/auth_user.dart';
import 'package:memento/features/auth/domain/entities/user_profile.dart';
import 'package:memento/features/auth/data/models/user_profile_model.dart';
import 'package:memento/features/auth/utils/google_sign_in_helper.dart';
import 'package:memento/core/errors/app_exceptions.dart';


abstract class AuthRemoteDataSource {
  Stream<AuthUser?> get authStateChanges;
  AuthUser? get currentUser;
  Future<void> signInWithEmail({
    required String email,
    required String password,
  });
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });
  Future<void> signInWithGoogle();

  Future<void> signOut();
  Future<void> sendPasswordResetEmail(String email);
  Future<void> sendEmailVerification();
  Future<void> reloadUser();
  Future<UserProfile?> getUserProfile(String uid);
  Future<void> updateProfile(String displayName);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthRemoteDataSourceImpl(this._firebaseAuth, this._firestore);

  String _mapFirebaseError(String code, String? defaultMessage) {
    final normalizedCode = code.toLowerCase().replaceAll('_', '-');
    switch (normalizedCode) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
        return 'No account was found for this email.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'error-invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Your password is too weak. Please use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few moments and try again.';
      case 'network-request-failed':
        return 'Network connection failed. Please check your internet connection.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled for this project.';
      case 'channel-error':
        return 'Please enter both email and password.';
      default:
        return defaultMessage ?? 'Authentication failed. Please try again.';
    }
  }

  AuthUser? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      authProvider: user.providerData.isNotEmpty
          ? user.providerData.first.providerId
          : 'firebase',
    );
  }

  @override
  Stream<AuthUser?> get authStateChanges =>
      _firebaseAuth.authStateChanges().map(_mapFirebaseUser);

  @override
  AuthUser? get currentUser => _mapFirebaseUser(_firebaseAuth.currentUser);

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final sanitizedEmail = email.trim();
    debugPrint(
      '[AUTH_DIAGNOSTIC] signInWithEmail starting: '
      'emailLength=${sanitizedEmail.length}, '
      'emailContainsAt=${sanitizedEmail.contains('@')}, '
      'passwordLength=${password.length}, '
      'currentUserBeforeCall=${_firebaseAuth.currentUser?.uid != null}',
    );

    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: sanitizedEmail,
        password: password,
      );
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithEmail succeeded: '
        'uid=${credential.user?.uid}, '
        'emailVerified=${credential.user?.emailVerified}, '
        'providerDataCount=${credential.user?.providerData.length}',
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithEmail FirebaseAuthException: '
        'code=${e.code}, '
        'message=${e.message}',
      );
      throw AuthenticationException(
        _mapFirebaseError(e.code, e.message),
        code: e.code,
      );
    } catch (e, stack) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithEmail unexpected error: '
        'type=${e.runtimeType}, '
        'error=$e\n$stack',
      );
      throw AuthenticationException(
        'An unexpected error occurred during sign in.',
        details: e.toString(),
      );
    }
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final sanitizedEmail = email.trim();
    final sanitizedName = displayName.trim();
    debugPrint(
      '[AUTH_DIAGNOSTIC] signUpWithEmail starting: '
      'emailLength=${sanitizedEmail.length}, '
      'passwordLength=${password.length}, '
      'nameLength=${sanitizedName.length}',
    );

    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: sanitizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        if (sanitizedName.isNotEmpty) {
          try {
            await user.updateDisplayName(sanitizedName);
          } catch (e) {
            debugPrint('[AUTH_DIAGNOSTIC] updateDisplayName non-fatal error: $e');
          }
        }

        try {
          await user.sendEmailVerification();
          debugPrint('[AUTH_DIAGNOSTIC] Verification email sent to ${user.uid}');
        } catch (e) {
          debugPrint('[AUTH_DIAGNOSTIC] sendEmailVerification non-fatal error: $e');
        }

        try {
          final profile = UserProfile(
            uid: user.uid,
            displayName: sanitizedName.isNotEmpty ? sanitizedName : null,
            email: sanitizedEmail,
            photoUrl: null,
            authProvider: 'password',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          await _firestore
              .collection('users')
              .doc(user.uid)
              .set(UserProfileModel.toJson(profile));
          debugPrint('[AUTH_DIAGNOSTIC] Firestore user profile saved for ${user.uid}');
        } catch (dbError) {
          debugPrint('[AUTH_DIAGNOSTIC] Failed to save user profile to Firestore (non-fatal): $dbError');
        }
      }
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signUpWithEmail FirebaseAuthException: '
        'code=${e.code}, '
        'message=${e.message}',
      );
      throw AuthenticationException(
        _mapFirebaseError(e.code, e.message),
        code: e.code,
      );
    } catch (e, stack) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signUpWithEmail unexpected error: '
        'type=${e.runtimeType}, '
        'error=$e\n$stack',
      );
      throw AuthenticationException(
        'An unexpected error occurred during sign up.',
        details: e.toString(),
      );
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      UserCredential userCredential;

      if (kIsWeb) {
        userCredential = await _firebaseAuth.signInWithPopup(
          GoogleAuthProvider(),
        );
      } else {
        final credential = await signInWithGoogleMobile(_firebaseAuth);
        if (credential == null) {
          throw AuthenticationException(
            'User cancelled sign-in.',
            code: 'sign_in_canceled',
          );
        }
        userCredential = credential;
      }

      final user = userCredential.user;

      if (user != null) {
        try {
          final userDoc = await _firestore
              .collection('users')
              .doc(user.uid)
              .get();
          if (!userDoc.exists) {
            final profile = UserProfile(
              uid: user.uid,
              displayName: user.displayName,
              email: user.email,
              photoUrl: user.photoURL,
              authProvider: 'google.com',
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            await _firestore
                .collection('users')
                .doc(user.uid)
                .set(UserProfileModel.toJson(profile));
          }
        } catch (dbError) {
          debugPrint('[AUTH_DIAGNOSTIC] Firestore Google profile sync skipped (non-fatal): $dbError');
        }
      }
    } on AuthenticationException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithGoogle FirebaseAuthException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthenticationException(
        _mapFirebaseError(e.code, e.message),
        code: e.code,
      );
    } on PlatformException catch (e) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithGoogle PlatformException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthenticationException(
        _mapGooglePlatformError(e),
        code: e.code,
        details: e.message,
      );
    } catch (e, stack) {
      debugPrint(
        '[AUTH_DIAGNOSTIC] signInWithGoogle unexpected error: '
        'type=${e.runtimeType}, error=$e\n$stack',
      );
      throw AuthenticationException(
        'Authentication failed. Please try again.',
        details: e.toString(),
      );
    }
  }

  String _mapGooglePlatformError(PlatformException e) {
    final code = e.code.toLowerCase();
    final msg = (e.message ?? '').toLowerCase();

    if (code.contains('cancel') || msg.contains('cancel')) {
      return 'User cancelled sign-in.';
    }
    if (code.contains('network') || msg.contains('network') || msg.contains('apiexception: 7')) {
      return 'Unable to connect. Check your internet connection.';
    }
    if (code.contains('play_services') ||
        code.contains('service_missing') ||
        code.contains('service_updating') ||
        code.contains('service_disabled') ||
        msg.contains('play services')) {
      return 'Google Play Services is unavailable or needs updating.';
    }
    if (code == 'sign_in_failed' ||
        msg.contains('apiexception: 10') ||
        msg.contains('apiexception: 12500') ||
        msg.contains('developer_error')) {
      return 'Google Sign-In is not configured correctly.';
    }
    return 'Authentication failed. Please try again.';
  }



  @override
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    try {
      if (!kIsWeb) {
        await signOutGoogleMobile();
      }
    } catch (_) {
      // Ignore errors
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthenticationException(
        _mapFirebaseError(e.code, e.message),
        code: e.code,
      );
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthenticationException(
        _mapFirebaseError(e.code, e.message),
        code: e.code,
      );
    } catch (e) {
      throw AuthenticationException(
        'An unexpected error occurred during email verification.',
      );
    }
  }

  @override
  Future<void> reloadUser() async {
    await _firebaseAuth.currentUser?.reload();
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserProfileModel.fromJson(doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint('[AUTH_DIAGNOSTIC] getUserProfile skipped (Firestore optional): $e');
      return null;
    }
  }

  @override
  Future<void> updateProfile(String displayName) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw AuthenticationException('No user logged in.');
      }
      
      await user.updateDisplayName(displayName);
      
      try {
        await _firestore.collection('users').doc(user.uid).update({
          'displayName': displayName,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      } catch (dbError) {
        debugPrint('[AUTH_DIAGNOSTIC] Firestore updateProfile skipped (non-fatal): $dbError');
      }
    } catch (e) {
      if (e is AuthenticationException) rethrow;
      throw AuthenticationException('Failed to update profile: $e');
    }
  }
}
