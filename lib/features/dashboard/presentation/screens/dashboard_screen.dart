import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/dashboard/application/dashboard_state.dart';
import 'package:studyflow_ai/features/dashboard/presentation/widgets/dashboard_cards.dart';
import 'package:studyflow_ai/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:studyflow_ai/features/dashboard/presentation/widgets/dashboard_insights.dart';
import 'package:studyflow_ai/features/recommendations/application/recommendation_provider.dart';

/// The responsive StudyFlow command centre.
class DashboardScreen extends ConsumerWidget {
  /// Creates the dashboard screen.
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardStateProvider);
    final user = ref.watch(authControllerProvider).value;
    final recommendation = ref.watch(studyRecommendationProvider);
    final weeklyMinutes = dashboard.weeklyStudy.fold<int>(
      0,
      (total, day) => total + day.minutes,
    );

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Dashboard'),
            actions: [
              IconButton(
                tooltip: 'Toggle theme',
                onPressed: ref.read(themeModeProvider.notifier).toggle,
                icon: Icon(
                  Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: ref.read(authControllerProvider.notifier).signOut,
                icon: const Icon(Icons.logout_rounded),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: Column(
                    children: [
                      DashboardHeader(
                        displayName: user?.displayName ?? 'Student',
                        completedMinutes: dashboard.completedMinutes,
                        goalMinutes: dashboard.dailyGoalMinutes,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      DashboardMetrics(
                        streakDays: dashboard.streakDays,
                        completedTasks: dashboard.completedTasks,
                        totalTasks: dashboard.totalTasks,
                        weeklyMinutes: weeklyMinutes,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 860) {
                            return Column(
                              children: [
                                WeeklyStudyChart(days: dashboard.weeklyStudy),
                                const SizedBox(height: AppSpacing.xl),
                                FocusRecommendationCard(
                                  recommendation: recommendation,
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                TodayPlanCard(items: dashboard.plan),
                                const SizedBox(height: AppSpacing.xl),
                                SubjectProgressCard(
                                  subjects: dashboard.subjects,
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                const QuickActionsCard(),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: WeeklyStudyChart(
                                      days: dashboard.weeklyStudy,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xl),
                                  Expanded(
                                    flex: 3,
                                    child: FocusRecommendationCard(
                                      recommendation: recommendation,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: TodayPlanCard(items: dashboard.plan),
                                  ),
                                  const SizedBox(width: AppSpacing.xl),
                                  Expanded(
                                    flex: 3,
                                    child: Column(
                                      children: [
                                        SubjectProgressCard(
                                          subjects: dashboard.subjects,
                                        ),
                                        const SizedBox(height: AppSpacing.xl),
                                        const QuickActionsCard(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
