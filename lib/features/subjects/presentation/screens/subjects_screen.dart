import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/presentation/widgets/study_subject_card.dart';
import 'package:studyflow_ai/features/subjects/presentation/widgets/subject_form_dialog.dart';

/// Responsive subject management workspace.
class SubjectsScreen extends ConsumerStatefulWidget {
  /// Creates the subjects screen.
  const SubjectsScreen({super.key});

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm([StudySubject? subject]) async {
    final draft = await showDialog<SubjectDraft>(
      context: context,
      builder: (context) => SubjectFormDialog(subject: subject),
    );
    if (draft == null) return;
    final controller = ref.read(subjectsControllerProvider.notifier);
    if (subject == null) {
      await controller.create(draft);
    } else {
      await controller.updateSubject(subject, draft);
    }
  }

  Future<void> _confirmArchive(StudySubject subject) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive subject?'),
        content: Text(
          '${subject.name} will be hidden from active study views. Its data '
          'will remain stored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(subjectsControllerProvider.notifier).archive(subject);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsState = ref.watch(subjectsControllerProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Subjects'),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SubjectsHeader(onAdd: _openForm),
                      const SizedBox(height: AppSpacing.xl),
                      TextField(
                        key: const Key('subjectSearchField'),
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _query = value.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: 'Search subjects',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      subjectsState.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(48),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (error, stackTrace) => _SubjectsError(
                          onRetry: () =>
                              ref.invalidate(subjectsControllerProvider),
                        ),
                        data: (subjects) {
                          final filtered = [
                            for (final subject in subjects)
                              if (_matches(subject)) subject,
                          ];
                          if (subjects.isEmpty) {
                            return _EmptySubjects(onAdd: _openForm);
                          }
                          if (filtered.isEmpty) {
                            return const _NoSearchResults();
                          }
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 390,
                                  mainAxisExtent: 270,
                                  crossAxisSpacing: AppSpacing.lg,
                                  mainAxisSpacing: AppSpacing.lg,
                                ),
                            itemBuilder: (context, index) {
                              final subject = filtered[index];
                              return StudySubjectCard(
                                subject: subject,
                                onOpen: () => context.go(
                                  '${AppRoutes.learningPath}'
                                  '?subjectId=${subject.id}',
                                ),
                                onEdit: () => _openForm(subject),
                                onArchive: () => _confirmArchive(subject),
                              );
                            },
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

  bool _matches(StudySubject subject) {
    if (_query.isEmpty) return true;
    return subject.name.toLowerCase().contains(_query) ||
        subject.description.toLowerCase().contains(_query);
  }
}

class _SubjectsHeader extends StatelessWidget {
  const _SubjectsHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your subjects',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Build focused spaces for every course you are mastering.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        FilledButton.icon(
          key: const Key('addSubjectButton'),
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add subject'),
        ),
      ],
    );
  }
}

class _EmptySubjects extends StatelessWidget {
  const _EmptySubjects({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: 56,
        ),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.auto_stories_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Create your first subject',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Add its importance and exam date now. Topics arrive next.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(onPressed: onAdd, child: const Text('Add subject')),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(48),
      child: Center(child: Text('No subjects match your search.')),
    );
  }
}

class _SubjectsError extends StatelessWidget {
  const _SubjectsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(width: AppSpacing.md),
            const Expanded(child: Text('Subjects could not be loaded.')),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
