import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/core/errors/app_exceptions.dart';
import 'package:memento/features/auth/domain/entities/auth_user.dart';
import 'package:memento/features/auth/domain/entities/user_profile.dart';
import 'package:memento/features/auth/domain/repositories/auth_repository.dart';
import 'package:memento/features/auth/presentation/providers/auth_provider.dart';
import 'package:memento/features/auth/presentation/screens/login_screen.dart';

class MockAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  int signInCallCount = 0;
  Completer<void>? signInCompleter;
  bool shouldThrow = false;
  AppException? exceptionToThrow;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    signInCallCount++;
    if (signInCompleter != null) {
      await signInCompleter!.future;
    }
    if (shouldThrow) {
      throw exceptionToThrow ??
          AuthenticationException(
            'Incorrect email or password.',
            code: 'invalid-credential',
          );
    }
    _currentUser = AuthUser(
      uid: 'uid_123',
      email: email,
      displayName: 'Test User',
      emailVerified: true,
      authProvider: 'password',
    );
    _controller.add(_currentUser);
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> reloadUser() async {}

  @override
  Future<UserProfile?> getUserProfile(String uid) async => null;

  @override
  Future<void> updateProfile(String displayName) async {}

  void dispose() {
    _controller.close();
  }
}

void main() {
  group('LoginScreen Widget & Interaction Tests', () {
    late MockAuthRepository mockRepo;

    setUp(() {
      mockRepo = MockAuthRepository();
    });

    tearDown(() {
      mockRepo.dispose();
    });

    Widget createTestWidget() {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const MaterialApp(
          home: LoginScreen(),
        ),
      );
    }

    testWidgets('Renders all primary login UI elements', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in to continue to Memento'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
    });

    testWidgets('Validates empty and malformed email/password inputs', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Tap Sign In with empty fields
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Email is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
      expect(mockRepo.signInCallCount, equals(0));

      // Enter invalid email
      await tester.enterText(find.byType(TextFormField).first, 'invalidemail');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email'), findsOneWidget);
      expect(mockRepo.signInCallCount, equals(0));
    });

    testWidgets('Prevents duplicate concurrent submissions on repeated button taps', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      mockRepo.signInCompleter = Completer<void>();

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'user@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'ValidPassword123');
      await tester.pumpAndSettle();

      // Tap Sign In once
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump(); // Triggers _onSignIn and sets _isSubmitting = true

      // Rapidly tap Sign In again multiple times while request is pending
      await tester.tap(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      // Verify that signInWithEmail was called exactly ONCE
      expect(mockRepo.signInCallCount, equals(1));

      // Resolve the in-flight request
      mockRepo.signInCompleter!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('Displays clean error message on authentication failure and restores button', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      mockRepo.shouldThrow = true;
      mockRepo.exceptionToThrow = AuthenticationException(
        'Incorrect email or password.',
        code: 'invalid-credential',
      );

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'user@example.com');
      await tester.enterText(find.byType(TextFormField).last, 'WrongPassword');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Verifies clean error message without raw AppException(message: ...) wrapper
      expect(find.text('Incorrect email or password.'), findsOneWidget);

      // Button should be restored and enabled for another attempt
      expect(mockRepo.signInCallCount, equals(1));
      final primaryButton = tester.widget<ElevatedButton>(find.byType(ElevatedButton).last);
      expect(primaryButton.onPressed, isNotNull);
    });
  });
}
