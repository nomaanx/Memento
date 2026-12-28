import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'core/router/app_router.dart';
import 'core/storage/preferences_storage.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/providers/auth_state_provider.dart';
import 'features/notifications/presentation/providers/notification_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase using FlutterFire-generated configuration.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
  }

  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const MementoApp(),
    ),
  );
}

class MementoApp extends ConsumerStatefulWidget {
  const MementoApp({super.key});

  @override
  ConsumerState<MementoApp> createState() => _MementoAppState();
}

class _MementoAppState extends ConsumerState<MementoApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initNotifications();
    });
  }

  void _initNotifications() {
    final router = ref.read(routerProvider);
    final pushService = ref.read(pushNotificationServiceProvider);

    pushService.initialize(
      onNavigate: (payload) {
        final targetRoute = payload.getSafeRoute();
        debugPrint('[NOTIFICATION_NAV] Navigating to: $targetRoute');
        router.push(targetRoute);
      },
    );

    // Initial check if user is already authenticated
    final authUser = ref.read(authRepositoryProvider).currentUser;
    if (authUser != null) {
      pushService.onUserAuthenticated(authUser.uid);
      ref.read(reminderSchedulerServiceProvider).syncAllTaskReminders(authUser.uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to auth changes for token registration & logout cleanup
    ref.listen<AuthState>(authStateProvider, (prev, next) {
      final pushService = ref.read(pushNotificationServiceProvider);
      final authUser = ref.read(authRepositoryProvider).currentUser;

      if (next == AuthState.authenticated && authUser != null) {
        pushService.onUserAuthenticated(authUser.uid);
        ref.read(reminderSchedulerServiceProvider).syncAllTaskReminders(authUser.uid);
      } else if (next == AuthState.unauthenticated) {
        pushService.onUserSignedOut();
      }
    });

    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'SignalDesk',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
