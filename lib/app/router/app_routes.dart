import 'package:flutter/material.dart';

/// Describes a top-level destination in the responsive application shell.
class AppDestination {
  /// Creates a shell destination.
  const AppDestination({
    required this.label,
    required this.path,
    required this.icon,
    required this.selectedIcon,
    required this.description,
  });

  /// Human-readable destination label.
  final String label;

  /// Absolute route location.
  final String path;

  /// Icon shown when the destination is inactive.
  final IconData icon;

  /// Icon shown when the destination is selected.
  final IconData selectedIcon;

  /// Short destination description.
  final String description;
}

/// Central route and navigation metadata.
abstract final class AppRoutes {
  /// Sign-in route.
  static const login = '/login';

  /// Registration route.
  static const register = '/register';

  /// Dashboard route.
  static const dashboard = '/dashboard';

  /// Subjects route.
  static const subjects = '/subjects';

  /// Tasks route.
  static const tasks = '/tasks';

  /// Calendar route.
  static const calendar = '/calendar';

  /// Focus timer route.
  static const timer = '/timer';

  /// Learning path route.
  static const learningPath = '/learning-path';

  /// Analytics route.
  static const analytics = '/analytics';

  /// Settings route.
  static const settings = '/settings';

  /// Destinations displayed by the adaptive shell.
  static const destinations = <AppDestination>[
    AppDestination(
      label: 'Dashboard',
      path: dashboard,
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
      description: 'Your intelligent study command centre is taking shape.',
    ),
    AppDestination(
      label: 'Subjects',
      path: subjects,
      icon: Icons.auto_stories_outlined,
      selectedIcon: Icons.auto_stories_rounded,
      description: 'Organise subjects, topics, and confidence levels.',
    ),
    AppDestination(
      label: 'Tasks',
      path: tasks,
      icon: Icons.task_alt_outlined,
      selectedIcon: Icons.task_alt_rounded,
      description: 'Plan work with algorithm-powered priorities.',
    ),
    AppDestination(
      label: 'Calendar',
      path: calendar,
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      description: 'See deadlines, exams, and study sessions together.',
    ),
    AppDestination(
      label: 'Focus',
      path: timer,
      icon: Icons.timer_outlined,
      selectedIcon: Icons.timer_rounded,
      description: 'A calm space for focused study sessions.',
    ),
    AppDestination(
      label: 'Learning path',
      path: learningPath,
      icon: Icons.route_outlined,
      selectedIcon: Icons.route_rounded,
      description: 'Visualise prerequisites and the best route forward.',
    ),
    AppDestination(
      label: 'Analytics',
      path: analytics,
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
      description: 'Turn study history into useful progress signals.',
    ),
    AppDestination(
      label: 'Settings',
      path: settings,
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
      description: 'Shape StudyFlow AI around your study habits.',
    ),
  ];
}
