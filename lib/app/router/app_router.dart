import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/widgets/adaptive_app_shell.dart';
import 'package:studyflow_ai/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/authentication/presentation/screens/register_screen.dart';
import 'package:studyflow_ai/features/authentication/presentation/screens/sign_in_screen.dart';
import 'package:studyflow_ai/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:studyflow_ai/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:studyflow_ai/features/focus/presentation/screens/focus_timer_screen.dart';
import 'package:studyflow_ai/features/settings/presentation/screens/settings_screen.dart';
import 'package:studyflow_ai/features/subjects/presentation/screens/subjects_screen.dart';
import 'package:studyflow_ai/features/tasks/presentation/screens/task_manager_screen.dart';
import 'package:studyflow_ai/features/topics/presentation/screens/learning_path_screen.dart';

/// Builds a router whose guards react to the current authentication session.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authenticated = ref.watch(
    authControllerProvider.select((auth) => auth.value != null),
  );

  return GoRouter(
    initialLocation: authenticated ? AppRoutes.dashboard : AppRoutes.login,
    redirect: (context, state) {
      final onAuthRoute =
          state.uri.path == AppRoutes.login ||
          state.uri.path == AppRoutes.register;
      if (!authenticated && !onAuthRoute) return AppRoutes.login;
      if (authenticated && onAuthRoute) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AdaptiveAppShell(currentLocation: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: DashboardScreen()),
          ),
          GoRoute(
            path: AppRoutes.subjects,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SubjectsScreen()),
          ),
          GoRoute(
            path: AppRoutes.learningPath,
            pageBuilder: (context, state) => NoTransitionPage(
              child: LearningPathScreen(
                initialSubjectId: state.uri.queryParameters['subjectId'],
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.tasks,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TaskManagerScreen()),
          ),
          GoRoute(
            path: AppRoutes.analytics,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AnalyticsScreen()),
          ),
          GoRoute(
            path: AppRoutes.calendar,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: CalendarScreen()),
          ),
          GoRoute(
            path: AppRoutes.timer,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: FocusTimerScreen()),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SettingsScreen()),
          ),
        ],
      ),
    ],
  );
});
