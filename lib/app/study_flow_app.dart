import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/app/router/app_router.dart';
import 'package:studyflow_ai/core/theme/app_theme.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';

/// Configures routing, theming, and application-wide behavior.
class StudyFlowApp extends ConsumerWidget {
  /// Creates the StudyFlow AI application.
  const StudyFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'StudyFlow AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
