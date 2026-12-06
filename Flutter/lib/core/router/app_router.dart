import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/challenges/ui/challenges_screen.dart';
import '../../features/dashboard/ui/dashboard_screen.dart';
import '../../features/notifications/ui/notification_routes.dart';
import '../../features/lock/ui/lock_screen.dart';
import '../../features/onboarding/ui/consent_screen.dart';
import '../../features/onboarding/ui/permissions_screen.dart';
import '../../features/onboarding/ui/setup_apps_screen.dart';
import '../../features/onboarding/ui/setup_wake_screen.dart';
import '../../features/onboarding/ui/splash_screen.dart';
import '../../features/onboarding/ui/welcome_screen.dart';
import '../../features/settings/ui/app_list_screens.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../features/tasks/ui/tasks_screen.dart';
import '../widgets/main_shell.dart';

class Routes {
  Routes._();

  static const splash = '/';
  static const welcome = '/welcome';
  static const consent = '/consent';
  static const permissions = '/permissions';
  static const setup = '/setup';
  static const setupWake = '/setup/wake';
  static const home = '/home';
  static const tasks = '/tasks';
  static const challenges = '/challenges';
  static const settings = '/settings';
  static const limitedApps = '/settings/limited';
  static const trustedApps = '/settings/trusted';
  static const lock = '/lock';
  static const wake = '/wake';
  static const survey = '/survey';
}

final _rootKey = GlobalKey<NavigatorState>();

GoRouter buildRouter() => GoRouter(
      navigatorKey: _rootKey,
      initialLocation: Routes.splash,
      routes: [
        GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
        GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
        GoRoute(path: Routes.consent, builder: (_, _) => const ConsentScreen()),
        GoRoute(path: Routes.permissions, builder: (_, _) => const PermissionsScreen()),
        GoRoute(path: Routes.setup, builder: (_, _) => const SetupAppsScreen()),
        GoRoute(path: Routes.setupWake, builder: (_, _) => const SetupWakeScreen()),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const DashboardScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.tasks, builder: (_, _) => const TasksScreen())]),
            StatefulShellBranch(routes: [GoRoute(path: Routes.challenges, builder: (_, _) => const ChallengesScreen())]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: Routes.settings,
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(path: 'limited', parentNavigatorKey: _rootKey, builder: (_, _) => const LimitedAppsScreen()),
                  GoRoute(path: 'trusted', parentNavigatorKey: _rootKey, builder: (_, _) => const TrustedAppsScreen()),
                ],
              ),
            ]),
          ],
        ),
        GoRoute(
          path: Routes.lock,
          builder: (_, state) => LockScreen(
            kind: LockKind.parse(state.uri.queryParameters['kind']),
            package: state.uri.queryParameters['app'] ?? '',
          ),
        ),
        GoRoute(
          path: Routes.wake,
          builder: (_, state) => WakeCheckRoute(
            day: state.uri.queryParameters['day'] ?? '',
            guess: state.uri.queryParameters['guess'] ?? '08:00',
          ),
        ),
        GoRoute(path: Routes.survey, builder: (_, _) => const SurveyRoute()),
      ],
    );
