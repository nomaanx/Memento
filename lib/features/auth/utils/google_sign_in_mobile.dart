import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:memento/core/errors/app_exceptions.dart';

final GoogleSignIn _googleSignIn = GoogleSignIn(
  scopes: <String>['email', 'profile'],
);

Future<UserCredential?> signInWithGoogleMobile(FirebaseAuth auth) async {
  final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
  if (googleUser == null) {
    debugPrint('[AUTH_DIAGNOSTIC] Google Sign-In cancelled by user.');
    return null;
  }

  final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
  if (googleAuth.idToken == null && googleAuth.accessToken == null) {
    throw AuthenticationException(
      'Google Sign-In is not configured correctly.',
      code: 'missing_google_tokens',
      details: 'Both idToken and accessToken were null.',
    );
  }

  final OAuthCredential credential = GoogleAuthProvider.credential(
    accessToken: googleAuth.accessToken,
    idToken: googleAuth.idToken,
  );

  return await auth.signInWithCredential(credential);
}

Future<void> signOutGoogleMobile() async {
  try {
    await _googleSignIn.signOut();
  } catch (e) {
    debugPrint('[AUTH_DIAGNOSTIC] Google signOut non-fatal error: $e');
  }
}
