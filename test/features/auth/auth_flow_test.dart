import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/errors/app_exceptions.dart';
import 'package:memento/features/auth/domain/entities/auth_user.dart';
import 'package:memento/features/auth/domain/entities/user_profile.dart';
import 'package:memento/features/auth/domain/repositories/auth_repository.dart';
import 'package:memento/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:memento/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:memento/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:memento/features/auth/presentation/providers/auth_provider.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';

class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentAuthUser;
  UserProfile? mockRemoteProfile;
  bool shouldFailProfile = false;
  bool shouldFailSignIn = false;
  AppException? signInException;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  AuthUser? get currentUser => _currentAuthUser;

  void emitUser(AuthUser? user) {
    _currentAuthUser = user;
    _controller.add(user);
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (shouldFailSignIn) {
      throw signInException ??
          AuthenticationException(
            'Incorrect email or password.',
            code: 'invalid-credential',
          );
    }
    final user = AuthUser(
      uid: 'test_uid_123',
      email: email,
      displayName: 'Test User',
      emailVerified: true,
      authProvider: 'password',
    );
    emitUser(user);
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final user = AuthUser(
      uid: 'new_uid_456',
      email: email,
      displayName: displayName,
      emailVerified: false,
      authProvider: 'password',
    );
    emitUser(user);
  }

  @override
  Future<void> signInWithGoogle() async {
    final user = AuthUser(
      uid: 'google_uid_789',
      email: 'google@test.com',
      displayName: 'Google User',
      emailVerified: true,
      authProvider: 'google.com',
    );
    emitUser(user);
  }

  @override
  Future<void> signOut() async {
    emitUser(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> reloadUser() async {}

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    if (shouldFailProfile) {
      throw DatabaseException('Failed to get user profile from Firestore');
    }
    return mockRemoteProfile;
  }

  @override
  Future<void> updateProfile(String displayName) async {
    if (_currentAuthUser != null) {
      _currentAuthUser = AuthUser(
        uid: _currentAuthUser!.uid,
        email: _currentAuthUser!.email,
        displayName: displayName,
        photoUrl: _currentAuthUser!.photoUrl,
        emailVerified: _currentAuthUser!.emailVerified,
        authProvider: _currentAuthUser!.authProvider,
      );
      emitUser(_currentAuthUser);
    }
  }

  void dispose() {
    _controller.close();
  }
}

class FakeAuthLocalDataSource implements AuthLocalDataSource {
  UserProfile? savedProfile;
  bool cleared = false;

  @override
  Future<void> saveUserProfile(UserProfile profile) async {
    savedProfile = profile;
    cleared = false;
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    if (cleared) return null;
    return savedProfile?.uid == uid ? savedProfile : null;
  }

  @override
  Future<void> clearUserProfile() async {
    savedProfile = null;
    cleared = true;
  }
}

void main() {
  group('AuthRepositoryImpl Unit Tests', () {
    late FakeAuthRemoteDataSource remoteDs;
    late FakeAuthLocalDataSource localDs;
    late AuthRepository repository;

    setUp(() {
      remoteDs = FakeAuthRemoteDataSource();
      localDs = FakeAuthLocalDataSource();
      repository = AuthRepositoryImpl(remoteDs, localDs);
    });

    tearDown(() {
      remoteDs.dispose();
    });

    test('Successful signInWithEmail syncs remote profile to local cache', () async {
      remoteDs.mockRemoteProfile = UserProfile(
        uid: 'test_uid_123',
        email: 'user@example.com',
        displayName: 'Test User',
        authProvider: 'password',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await repository.signInWithEmail(
        email: 'user@example.com',
        password: 'Password123!',
      );

      expect(repository.currentUser, isNotNull);
      expect(repository.currentUser!.uid, equals('test_uid_123'));
      expect(localDs.savedProfile, isNotNull);
      expect(localDs.savedProfile!.displayName, equals('Test User'));
    });

    test('Firestore failure during profile sync does NOT abort authentication', () async {
      remoteDs.shouldFailProfile = true;

      // Even though Firestore throws DatabaseException, signInWithEmail should succeed
      await repository.signInWithEmail(
        email: 'user@example.com',
        password: 'Password123!',
      );

      expect(repository.currentUser, isNotNull);
      expect(repository.currentUser!.uid, equals('test_uid_123'));
      // Fallback profile should be cached locally
      expect(localDs.savedProfile, isNotNull);
      expect(localDs.savedProfile!.email, equals('user@example.com'));
    });

    test('signOut clears both remote session and local cached profile', () async {
      await repository.signInWithEmail(
        email: 'user@example.com',
        password: 'Password123!',
      );
      expect(repository.currentUser, isNotNull);

      await repository.signOut();

      expect(repository.currentUser, isNull);
      expect(localDs.savedProfile, isNull);
      expect(localDs.cleared, isTrue);
    });
  });

  group('AuthNotifier & AuthState Riverpod Tests', () {
    late FakeAuthRemoteDataSource remoteDs;
    late FakeAuthLocalDataSource localDs;
    late ProviderContainer container;

    setUp(() {
      remoteDs = FakeAuthRemoteDataSource();
      localDs = FakeAuthLocalDataSource();
      container = ProviderContainer(
        overrides: [
          authRemoteDataSourceProvider.overrideWithValue(remoteDs),
          authLocalDataSourceProvider.overrideWithValue(localDs),
          authRepositoryProvider.overrideWithValue(
            AuthRepositoryImpl(remoteDs, localDs),
          ),
        ],
      );
    });

    tearDown(() {
      container.dispose();
      remoteDs.dispose();
    });

    test('Initial state is AuthState.initial, then syncs to unauthenticated when user is null', () async {
      final initial = container.read(authStateProvider);
      expect(initial, equals(AuthState.initial));

      remoteDs.emitUser(null);
      await Future<void>.delayed(Duration.zero);

      final state = container.read(authStateProvider);
      expect(state, equals(AuthState.unauthenticated));
    });

    test('signInWithEmail transitions to loading and resolves to authenticated on success', () async {
      final notifier = container.read(authStateProvider.notifier);

      final future = notifier.signInWithEmail('user@test.com', 'Pass1234!');
      expect(container.read(authStateProvider), equals(AuthState.loading));

      await future;
      await Future<void>.delayed(Duration.zero);

      expect(container.read(authStateProvider), equals(AuthState.authenticated));
      expect(notifier.currentUser?.email, equals('user@test.com'));
    });

    test('signInWithEmail transitions to error on invalid credentials and rethrows', () async {
      remoteDs.shouldFailSignIn = true;
      remoteDs.signInException = AuthenticationException(
        'Incorrect email or password.',
        code: 'invalid-credential',
      );

      final notifier = container.read(authStateProvider.notifier);

      expect(
        () => notifier.signInWithEmail('wrong@test.com', 'badpass'),
        throwsA(isA<AuthenticationException>().having(
          (e) => e.message,
          'message',
          'Incorrect email or password.',
        )),
      );

      await Future<void>.delayed(Duration.zero);
      expect(container.read(authStateProvider), equals(AuthState.error));
    });

    test('signInWithEmail handles network failure exception cleanly', () async {
      remoteDs.shouldFailSignIn = true;
      remoteDs.signInException = AuthenticationException(
        'Network connection failed. Please check your internet connection.',
        code: 'network-request-failed',
      );

      final notifier = container.read(authStateProvider.notifier);

      expect(
        () => notifier.signInWithEmail('user@test.com', 'pass123'),
        throwsA(isA<AuthenticationException>().having(
          (e) => e.code,
          'code',
          'network-request-failed',
        )),
      );

      await Future<void>.delayed(Duration.zero);
      expect(container.read(authStateProvider), equals(AuthState.error));
    });

    test('Unverified password user transitions to emailVerificationRequired', () async {
      final notifier = container.read(authStateProvider.notifier);

      await notifier.signUpWithEmail('new@test.com', 'Password123!', 'Newbie');
      await Future<void>.delayed(Duration.zero);

      expect(container.read(authStateProvider), equals(AuthState.emailVerificationRequired));
    });

    test('Logout transitions state to unauthenticated, and subsequent login succeeds', () async {
      final notifier = container.read(authStateProvider.notifier);

      await notifier.signInWithEmail('user@test.com', 'Password123!');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(authStateProvider), equals(AuthState.authenticated));

      await notifier.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(authStateProvider), equals(AuthState.unauthenticated));

      // Subsequent login
      await notifier.signInWithEmail('user@test.com', 'Password123!');
      await Future<void>.delayed(Duration.zero);
      expect(container.read(authStateProvider), equals(AuthState.authenticated));
    });
  });

  group('AppException Formatting Tests', () {
    test('AppException toString returns clean message instead of debug metadata', () {
      final ex = AuthenticationException(
        'Incorrect email or password.',
        code: 'invalid-credential',
      );
      expect(ex.toString(), equals('Incorrect email or password.'));
      expect(ex.message, equals('Incorrect email or password.'));
      expect(ex.code, equals('invalid-credential'));
    });
  });
}
