import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/router/app_router.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';

void main() {
  group('GoRouter authRedirectGuard Unit Tests', () {
    test('Unauthenticated user attempting to access /home is redirected to /login', () {
      final redirect = authRedirectGuard(
        authState: AuthState.unauthenticated,
        matchedLocation: '/home',
      );
      expect(redirect, equals('/login'));
    });

    test('Unauthenticated user accessing protected routes is redirected to /login', () {
      for (final path in ['/tasks', '/projects', '/focus', '/notes', '/profile', '/analytics']) {
        final redirect = authRedirectGuard(
          authState: AuthState.unauthenticated,
          matchedLocation: path,
        );
        expect(redirect, equals('/login'), reason: 'Path $path should redirect to /login');
      }
    });

    test('Unauthenticated user accessing public auth routes is not redirected', () {
      for (final path in ['/login', '/register', '/forgot-password']) {
        final redirect = authRedirectGuard(
          authState: AuthState.unauthenticated,
          matchedLocation: path,
        );
        expect(redirect, isNull, reason: 'Path $path should not redirect');
      }
    });

    test('AuthState.error on public auth routes stays on route without redirect', () {
      final redirect = authRedirectGuard(
        authState: AuthState.error,
        matchedLocation: '/login',
      );
      expect(redirect, isNull);
    });

    test('AuthState.error on protected route is redirected to /login', () {
      final redirect = authRedirectGuard(
        authState: AuthState.error,
        matchedLocation: '/home',
      );
      expect(redirect, equals('/login'));
    });

    test('Authenticated user attempting to access auth routes is redirected to /home', () {
      for (final path in ['/login', '/register', '/forgot-password', '/splash', '/email-verification']) {
        final redirect = authRedirectGuard(
          authState: AuthState.authenticated,
          matchedLocation: path,
        );
        expect(redirect, equals('/home'), reason: 'Path $path should redirect to /home');
      }
    });

    test('Authenticated user accessing protected routes is not redirected', () {
      for (final path in ['/home', '/tasks', '/projects', '/focus', '/notes']) {
        final redirect = authRedirectGuard(
          authState: AuthState.authenticated,
          matchedLocation: path,
        );
        expect(redirect, isNull, reason: 'Path $path should not redirect');
      }
    });

    test('User with emailVerificationRequired is redirected to /email-verification', () {
      final homeRedirect = authRedirectGuard(
        authState: AuthState.emailVerificationRequired,
        matchedLocation: '/home',
      );
      expect(homeRedirect, equals('/email-verification'));

      final verificationRedirect = authRedirectGuard(
        authState: AuthState.emailVerificationRequired,
        matchedLocation: '/email-verification',
      );
      expect(verificationRedirect, isNull);
    });

    test('AuthState.initial and loading on /splash do not redirect', () {
      final initialRedirect = authRedirectGuard(
        authState: AuthState.initial,
        matchedLocation: '/splash',
      );
      expect(initialRedirect, isNull);

      final loadingRedirect = authRedirectGuard(
        authState: AuthState.loading,
        matchedLocation: '/splash',
      );
      expect(loadingRedirect, isNull);
    });
  });
}
