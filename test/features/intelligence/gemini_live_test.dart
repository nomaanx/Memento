// ignore_for_file: avoid_print, depend_on_referenced_packages
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:memento/firebase_options.dart';

class ProxyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (uri) {
      print('[HTTP_REQUEST_URI] Target URI: $uri');
      return 'DIRECT';
    };
    return client;
  }
}

class TestFirebaseAppPlatform extends FirebaseAppPlatform {
  TestFirebaseAppPlatform(super.name, super.options);

  @override
  bool get isAutomaticDataCollectionEnabled => false;

  @override
  Future<void> setAutomaticDataCollectionEnabled(bool enabled) async {}

  @override
  Future<void> setAutomaticResourceManagementEnabled(bool enabled) async {}

  @override
  Future<void> delete() async {}
}

class TestFirebasePlatform extends FirebasePlatform {
  final Map<String, FirebaseAppPlatform> _apps = {};

  TestFirebasePlatform() : super();

  @override
  FirebaseAppPlatform app([String name = defaultFirebaseAppName]) {
    return _apps[name] ??
        TestFirebaseAppPlatform(
          name,
          DefaultFirebaseOptions.android,
        );
  }

  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async {
    final appName = name ?? defaultFirebaseAppName;
    final appPlatform = TestFirebaseAppPlatform(
      appName,
      options ?? DefaultFirebaseOptions.android,
    );
    _apps[appName] = appPlatform;
    return appPlatform;
  }

  @override
  List<FirebaseAppPlatform> get apps => _apps.values.toList();
}

void main() {
  test('Inspect HTTP Request URI for Gemini', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = ProxyHttpOverrides();
    FirebasePlatform.instance = TestFirebasePlatform();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.android,
    );

    String? liveError;
    try {
      final googleAi = FirebaseAI.googleAI();
      final model = googleAi.generativeModel(
        model: 'gemini-2.5-flash',
      );

      final response = await model.generateContent([
        Content.text('Hello'),
      ]);
      print('[AI_INSPECT] response: ${response.text}');
    } catch (e) {
      liveError = e.toString();
      print('[AI_INSPECT] Live call result: $liveError');
    }

    expect(liveError, contains('Firebase App Check token is invalid'));
  });
}
