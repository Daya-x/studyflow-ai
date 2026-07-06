import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/widgets/deeplink_branding.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';

/// Persists whether an account has completed the first-login guide.
abstract interface class OnboardingStore {
  /// Returns whether the guide has been completed for [userId].
  bool isComplete(String userId);

  /// Marks the guide as completed for [userId].
  void markComplete(String userId);
}

class _HiveOnboardingStore implements OnboardingStore {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.settings);

  String _key(String userId) => 'onboardingComplete:$userId';

  @override
  bool isComplete(String userId) =>
      _box.get(_key(userId), defaultValue: false) == true;

  @override
  void markComplete(String userId) {
    _box.put(_key(userId), true);
  }
}

/// Storage used by the first-login guide.
final onboardingStoreProvider = Provider<OnboardingStore>(
  (ref) => _HiveOnboardingStore(),
);

/// Shows a short walkthrough once for each local user account.
class FirstLoginGuideHost extends ConsumerStatefulWidget {
  /// Creates the onboarding host.
  const FirstLoginGuideHost({required this.child, super.key});

  /// Authenticated application shell.
  final Widget child;

  @override
  ConsumerState<FirstLoginGuideHost> createState() =>
      _FirstLoginGuideHostState();
}

class _FirstLoginGuideHostState extends ConsumerState<FirstLoginGuideHost> {
  static final Set<String> _activeGuides = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showGuideIfNeeded());
  }

  Future<void> _showGuideIfNeeded() async {
    final user = ref.read(authControllerProvider).value;
    if (user == null || !mounted) return;

    final store = ref.read(onboardingStoreProvider);
    if (store.isComplete(user.id)) return;
    final key = user.id;
    if (!_activeGuides.add(key)) return;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => _FirstLoginGuideDialog(
          onComplete: () => store.markComplete(user.id),
        ),
      );
    } finally {
      _activeGuides.remove(key);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _FirstLoginGuideDialog extends StatefulWidget {
  const _FirstLoginGuideDialog({required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<_FirstLoginGuideDialog> createState() => _FirstLoginGuideDialogState();
}

class _FirstLoginGuideDialogState extends State<_FirstLoginGuideDialog> {
  final _pageController = PageController();
  var _page = 0;

  static const _pages = [
    _GuidePageData(
      icon: Icons.auto_stories_rounded,
      title: 'Start with your subjects',
      description:
          'Add each subject, then create its topics. Set confidence and '
          'difficulty so StudyFlow understands where you need the most help.',
      action: 'Open Subjects from the navigation menu.',
    ),
    _GuidePageData(
      icon: Icons.task_alt_rounded,
      title: 'Add the work you need to finish',
      description:
          'Create tasks with deadlines and estimated study time. StudyFlow '
          'will automatically place the most useful task at the top.',
      action: 'Use Tasks to plan assignments, revision, and exam preparation.',
    ),
    _GuidePageData(
      icon: Icons.timer_rounded,
      title: 'Follow your daily study plan',
      description:
          'Check the Dashboard recommendation, start a Focus session, and use '
          'Learning path when one topic must be understood before another.',
      action: 'Your progress and focus minutes update automatically.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _complete();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _complete() {
    widget.onComplete();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isLastPage = _page == _pages.length - 1;

    return PopScope(
      canPop: false,
      child: Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your first StudyFlow session',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            'A quick guide to getting useful recommendations.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Flexible(
                  child: SizedBox(
                    height: 300,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _pages.length,
                      onPageChanged: (value) => setState(() => _page = value),
                      itemBuilder: (context, index) =>
                          _GuidePage(data: _pages[index]),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < _pages.length; index++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: index == _page ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: index == _page
                              ? scheme.primary
                              : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    TextButton(
                      key: const Key('skipOnboardingButton'),
                      onPressed: _complete,
                      child: const Text('Skip guide'),
                    ),
                    FilledButton.icon(
                      key: Key(
                        isLastPage
                            ? 'finishOnboardingButton'
                            : 'nextOnboardingButton',
                      ),
                      onPressed: _next,
                      icon: Icon(
                        isLastPage
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(isLastPage ? 'Start studying' : 'Next'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const PoweredByDeepLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuidePage extends StatelessWidget {
  const _GuidePage({required this.data});

  final _GuidePageData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(data.icon, size: 40, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: scheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(data.action)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidePageData {
  const _GuidePageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final String action;
}
