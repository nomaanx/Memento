import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/auth/domain/repositories/auth_repository.dart';
import 'package:memento/features/auth/presentation/providers/auth_provider.dart';
import 'package:memento/features/auth/domain/entities/auth_user.dart';

enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  emailVerificationRequired,
  error,
}

class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repository;
  StreamSubscription<AuthUser?>? _authSubscription;

  AuthUser? get currentUser => _repository.currentUser;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    _init();
    ref.onDispose(() {
      _authSubscription?.cancel();
    });
    return AuthState.initial;
  }

  void _init() {
    _authSubscription?.cancel();
    _authSubscription = _repository.authStateChanges.listen(
      (user) {
        debugPrint(
          '[AUTH_DIAGNOSTIC] authStateChanges stream emitted: '
          'uid=${user?.uid}, verified=${user?.emailVerified}, provider=${user?.authProvider}',
        );
        if (user == null) {
          state = AuthState.unauthenticated;
        } else if (!user.emailVerified && user.authProvider == 'password') {
          state = AuthState.emailVerificationRequired;
        } else {
          state = AuthState.authenticated;
        }
      },
      onError: (error) {
        debugPrint('[AUTH_DIAGNOSTIC] authStateChanges stream error: $error');
        state = AuthState.error;
      },
    );
  }

  void _updateStateFromCurrentUser() {
    final user = _repository.currentUser;
    debugPrint(
      '[AUTH_DIAGNOSTIC] _updateStateFromCurrentUser: '
      'uid=${user?.uid}, verified=${user?.emailVerified}, provider=${user?.authProvider}',
    );
    if (user == null) {
      state = AuthState.unauthenticated;
    } else if (!user.emailVerified && user.authProvider == 'password') {
      state = AuthState.emailVerificationRequired;
    } else {
      state = AuthState.authenticated;
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    try {
      state = AuthState.loading;
      await _repository.signInWithEmail(email: email, password: password);
      _updateStateFromCurrentUser();
    } catch (e) {
      state = AuthState.error;
      rethrow;
    }
  }

  Future<void> signUpWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    try {
      state = AuthState.loading;
      await _repository.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      _updateStateFromCurrentUser();
    } catch (e) {
      state = AuthState.error;
      rethrow;
    }
  }

  Future<void> signInWithGoogle() async {
    if (state == AuthState.loading) return;
    try {
      state = AuthState.loading;
      await _repository.signInWithGoogle();
      _updateStateFromCurrentUser();
    } catch (e) {
      if (e.toString().contains('cancelled') || e.toString().contains('canceled')) {
        state = AuthState.unauthenticated;
      } else {
        state = AuthState.error;
      }
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      state = AuthState.loading;
      await _repository.signOut();
      state = AuthState.unauthenticated;
    } catch (e) {
      state = AuthState.error;
      rethrow;
    }
  }

  Future<void> updateProfile(String displayName) async {
    try {
      state = AuthState.loading;
      await _repository.updateProfile(displayName);
      await reloadUser();
    } catch (e) {
      state = AuthState.error;
      rethrow;
    }
  }

  Future<void> reloadUser() async {
    try {
      state = AuthState.loading;
      await _repository.reloadUser();
      _updateStateFromCurrentUser();
    } catch (e) {
      state = AuthState.error;
      rethrow;
    }
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
