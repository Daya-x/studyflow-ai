import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/demo/application/demo_data_controller.dart';
import 'package:studyflow_ai/features/settings/application/settings_controller.dart';

/// Offline-first application and focus preferences.
class SettingsScreen extends ConsumerWidget {
  /// Creates the settings screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final demoData = ref.watch(demoDataControllerProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Settings'),
            actions: [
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
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Make StudyFlow yours',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Preferences are saved on this device and work offline.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _SettingsCard(
                        title: 'Appearance',
                        icon: Icons.palette_outlined,
                        children: [
                          SegmentedButton<ThemeMode>(
                            expandedInsets: EdgeInsets.zero,
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              padding: WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 6),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text(
                                  'Light',
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text(
                                  'Dark',
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text(
                                  'System',
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                            ],
                            selected: {themeMode},
                            onSelectionChanged: (selection) => ref
                                .read(themeModeProvider.notifier)
                                .setMode(selection.single),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SettingsCard(
                        title: 'Focus routine',
                        icon: Icons.timer_outlined,
                        children: [
                          _DurationSetting(
                            label: 'Focus duration',
                            value: settings.focusMinutes,
                            minimum: 5,
                            maximum: 90,
                            divisions: 17,
                            onChanged: ref
                                .read(settingsControllerProvider.notifier)
                                .setFocusMinutes,
                          ),
                          const Divider(),
                          _DurationSetting(
                            label: 'Short break',
                            value: settings.breakMinutes,
                            minimum: 1,
                            maximum: 30,
                            divisions: 29,
                            onChanged: ref
                                .read(settingsControllerProvider.notifier)
                                .setBreakMinutes,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Auto-start break'),
                            subtitle: const Text(
                              'Begin a short break when focus time ends.',
                            ),
                            value: settings.autoStartBreak,
                            onChanged: ref
                                .read(settingsControllerProvider.notifier)
                                .setAutoStartBreak,
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Completion sound'),
                            subtitle: const Text(
                              'Allow audible feedback when a session ends.',
                            ),
                            value: settings.soundEnabled,
                            onChanged: ref
                                .read(settingsControllerProvider.notifier)
                                .setSoundEnabled,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _DemoReadinessCard(demoData: demoData),
                      const SizedBox(height: AppSpacing.lg),
                      const _SettingsCard(
                        title: 'Data and privacy',
                        icon: Icons.shield_outlined,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.cloud_done_outlined),
                            title: Text('Cloud-synced, local-first storage'),
                            subtitle: Text(
                              'Subjects, tasks, learning paths, and preferences '
                              'work offline and synchronize with your account.',
                            ),
                          ),
                        ],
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

class _DemoReadinessCard extends ConsumerWidget {
  const _DemoReadinessCard({required this.demoData});

  final AsyncValue<DemoDataState> demoData;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = demoData.maybeWhen(
      data: (value) => value,
      orElse: () => null,
    );
    final loading = demoData.isLoading;
    return _SettingsCard(
      title: 'Demo readiness',
      icon: Icons.rocket_launch_outlined,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.auto_awesome_outlined),
          title: const Text('Polished sample workflow'),
          subtitle: Text(
            state?.isInstalled ?? false
                ? 'Sample data loaded. Press again to refresh the same demo set.'
                : 'Load connected subjects, topics, prerequisites, tasks, '
                      'deadlines, and one completed task for a clean demo.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          key: const Key('loadDemoDataButton'),
          onPressed: loading
              ? null
              : () async {
                  await ref
                      .read(demoDataControllerProvider.notifier)
                      .installSampleData();
                  if (!context.mounted) return;
                  final failed = ref.read(demoDataControllerProvider).hasError;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        failed
                            ? 'Sample data could not be loaded.'
                            : 'Sample data is ready for the final demo.',
                      ),
                    ),
                  );
                },
          icon: loading
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.dataset_outlined),
          label: Text(loading ? 'Loading sample data' : 'Load sample data'),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DurationSetting extends StatelessWidget {
  const _DurationSetting({
    required this.label,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int minimum;
  final int maximum;
  final int divisions;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('$value min', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: minimum.toDouble(),
          max: maximum.toDouble(),
          divisions: divisions,
          label: '$value minutes',
          onChanged: (next) => onChanged(next.round()),
        ),
      ],
    );
  }
}
