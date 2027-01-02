import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:memento/features/auth/presentation/screens/splash_screen.dart';
import 'package:memento/features/auth/presentation/screens/login_screen.dart';
import 'package:memento/features/auth/presentation/screens/signup_screen.dart';
import 'package:memento/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:memento/features/auth/presentation/screens/email_verification_screen.dart';
import 'package:memento/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:memento/features/projects/presentation/screens/projects_screen.dart';
import 'package:memento/features/projects/presentation/screens/project_details_screen.dart';
import 'package:memento/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:memento/features/tasks/presentation/screens/task_details_screen.dart';
import 'package:memento/features/tasks/presentation/screens/create_edit_task_screen.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/notes/presentation/screens/notes_screen.dart';
import 'package:memento/features/notes/presentation/screens/note_details_screen.dart';
import 'package:memento/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:memento/features/notes/domain/entities/note.dart';
import 'package:memento/features/search/presentation/screens/search_screen.dart';
import 'package:memento/features/profile/presentation/screens/profile_screen.dart';
import 'package:memento/features/goals/presentation/screens/goals_screen.dart';
import 'package:memento/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:memento/features/documents/presentation/screens/documents_screen.dart';
import 'package:memento/features/journal/presentation/screens/journal_screen.dart';
import 'package:memento/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:memento/features/explore/presentation/screens/explore_screen.dart';
import 'package:memento/features/command_center/presentation/screens/command_center_screen.dart';
import 'package:memento/features/signalos/presentation/screens/signalos_screens.dart';
import 'package:memento/features/command_center/presentation/screens/achievements_2027_screen.dart';
import 'package:memento/features/command_center/presentation/screens/january_2027_screen.dart';
import 'package:memento/features/command_center/presentation/screens/routine_screen.dart';
import 'package:memento/features/command_center/presentation/screens/roles_breakdown_screen.dart';
import 'package:memento/features/intelligence/presentation/screens/intelligence_hub_screen.dart';
import 'package:memento/features/command_center/presentation/screens/decision_journal_screen.dart';
import 'package:memento/features/command_center/presentation/screens/weekly_ceo_memo_screen.dart';
import 'package:memento/features/voice_agent/presentation/screens/voice_agent_screen.dart';
import 'package:memento/features/analytics/presentation/screens/progress_2027_screen.dart';
import 'package:memento/features/discipline/presentation/screens/instagram_blocker_screen.dart';
import 'package:memento/features/discipline/presentation/screens/penalties_screen.dart';
import 'package:memento/features/permissions/presentation/screens/permission_setup_screen.dart';
import 'package:memento/features/focus/presentation/screens/focus_studio_screen.dart';
import 'package:memento/features/notifications/presentation/screens/notification_settings_screen.dart';
import 'package:memento/features/intelligence/presentation/screens/memento_intelligence_screen.dart';

import '../layout/responsive_shell.dart';

class RouterNotifier extends ChangeNotifier {
  final Ref _ref;
  RouterNotifier(this._ref) {
    _ref.listen<AuthState>(
      authStateProvider,
      (previous, next) {
        debugPrint('[AUTH_DIAGNOSTIC] RouterNotifier: authState changed from $previous to $next');
        notifyListeners();
      },
    );
  }
}

String? authRedirectGuard({
  required AuthState authState,
  required String matchedLocation,
}) {
  final isAuthRoute = matchedLocation == '/login' ||
      matchedLocation == '/register' ||
      matchedLocation == '/forgot-password';

  switch (authState) {
    case AuthState.initial:
    case AuthState.loading:
      // Stay on current route or splash if we are initializing
      if (matchedLocation == '/splash') return null;
      return null;
    case AuthState.unauthenticated:
    case AuthState.error:
      return isAuthRoute ? null : '/login';
    case AuthState.emailVerificationRequired:
      if (matchedLocation == '/email-verification') return null;
      return '/email-verification';
    case AuthState.authenticated:
      if (isAuthRoute ||
          matchedLocation == '/splash' ||
          matchedLocation == '/email-verification') {
        return '/home';
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);

  return GoRouter(
    refreshListenable: notifier,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/email-verification',
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return ResponsiveShell(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/command-center',
            builder: (context, state) => const CommandCenterScreen(),
          ),
          GoRoute(
            path: '/achievements-2027',
            builder: (context, state) => const Achievements2027Screen(),
          ),
          GoRoute(
            path: '/january-2027',
            builder: (context, state) => const January2027Screen(),
          ),
          GoRoute(
            path: '/routine',
            builder: (context, state) => const RoutineScreen(),
          ),
          GoRoute(
            path: '/roles',
            builder: (context, state) => const RolesBreakdownScreen(),
          ),
          GoRoute(
            path: '/intelligence',
            builder: (context, state) => const IntelligenceHubScreen(),
          ),
          GoRoute(
            path: '/decisions',
            builder: (context, state) => const DecisionJournalScreen(),
          ),
          GoRoute(
            path: '/weekly-review',
            builder: (context, state) => const WeeklyCeoMemoScreen(),
          ),
          GoRoute(
            path: '/voice-agent',
            builder: (context, state) => const VoiceAgentScreen(),
          ),
          GoRoute(
            path: '/setup-permissions',
            builder: (context, state) => const PermissionSetupScreen(),
          ),
          GoRoute(
            path: '/penalties',
            builder: (context, state) => const PenaltiesScreen(),
          ),
          GoRoute(
            path: '/instagram-blocker',
            builder: (context, state) => const InstagramBlockerScreen(),
          ),
          GoRoute(
            path: '/progress-2027',
            builder: (context, state) => const Progress2027Screen(),
          ),
          GoRoute(
            path: '/signalos',
            builder: (context, state) => const SignalOsPulseScreen(),
            routes: [
              GoRoute(
                path: 'leads',
                builder: (context, state) => const SignalOsLeadsScreen(),
              ),
              GoRoute(
                path: 'proposals',
                builder: (context, state) => const SignalOsProposalsScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/focus',
            builder: (context, state) {
              final taskId = state.uri.queryParameters['taskId'];
              final projectId = state.uri.queryParameters['projectId'];
              return FocusStudioScreen(
                initialTaskId: taskId,
                initialProjectId: projectId,
              );
            },
          ),
          GoRoute(
            path: '/projects',
            builder: (context, state) => const ProjectsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return ProjectDetailsScreen(projectId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/tasks',
            builder: (context, state) => const TasksScreen(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (context, state) {
                  final initialProjectId = state.extra as String?;
                  return CreateEditTaskScreen(initialProjectId: initialProjectId);
                },
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return TaskDetailsScreen(taskId: id);
                },
              ),
              GoRoute(
                path: ':id/edit',
                builder: (context, state) {
                  final id = state.pathParameters['id'];
                  final task = state.extra as AppTask?;
                  return CreateEditTaskScreen(task: task, taskId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/notes',
            builder: (context, state) => const NotesScreen(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (context, state) => const NoteEditorScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = state.pathParameters['id']!;
                  return NoteDetailsScreen(noteId: id);
                },
              ),
              GoRoute(
                path: ':id/edit',
                builder: (context, state) {
                  final id = state.pathParameters['id'];
                  final note = state.extra as Note?;
                  return NoteEditorScreen(note: note, noteId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: '/search',
            builder: (context, state) => const SearchScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/goals',
            builder: (context, state) => const GoalsScreen(),
          ),
          GoRoute(
            path: '/calendar',
            builder: (context, state) => const CalendarScreen(),
          ),
          GoRoute(
            path: '/documents',
            builder: (context, state) => const DocumentsScreen(),
          ),
          GoRoute(
            path: '/journal',
            builder: (context, state) => const JournalScreen(),
          ),
          GoRoute(
            path: '/analytics',
            builder: (context, state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: '/explore',
            builder: (context, state) => const ExploreScreen(),
          ),
          GoRoute(
            path: '/settings/notifications',
            builder: (context, state) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: '/intelligence',
            builder: (context, state) => const MementoIntelligenceScreen(),
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      debugPrint('[AUTH_DIAGNOSTIC] Router redirect: authState=$authState, matchedLocation=${state.matchedLocation}');
      return authRedirectGuard(
        authState: authState,
        matchedLocation: state.matchedLocation,
      );
    },
  );
});
