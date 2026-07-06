import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';
import 'package:studyflow_ai/features/topics/presentation/widgets/dependency_dialog.dart';
import 'package:studyflow_ai/features/topics/presentation/widgets/learning_path_view.dart';
import 'package:studyflow_ai/features/topics/presentation/widgets/topic_form_dialog.dart';

/// Topic graph workspace with persisted prerequisites and traversal results.
class LearningPathScreen extends ConsumerStatefulWidget {
  /// Creates a learning path screen.
  const LearningPathScreen({this.initialSubjectId, super.key});

  /// Optional subject selected by a subject-card deep link.
  final String? initialSubjectId;

  @override
  ConsumerState<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends ConsumerState<LearningPathScreen> {
  String? _selectedSubjectId;

  Future<void> _addTopic(String subjectId) async {
    final draft = await showDialog<TopicDraft>(
      context: context,
      builder: (context) => const TopicFormDialog(),
    );
    if (draft == null) return;
    await ref
        .read(topicGraphControllerProvider.notifier)
        .createTopic(subjectId, draft);
  }

  Future<void> _connectTopics(String subjectId, List<StudyTopic> topics) async {
    final selection = await showDialog<DependencySelection>(
      context: context,
      builder: (context) => DependencyDialog(topics: topics),
    );
    if (selection == null) return;
    try {
      await ref
          .read(topicGraphControllerProvider.notifier)
          .addDependency(
            subjectId: subjectId,
            prerequisiteTopicId: selection.prerequisiteTopicId,
            dependentTopicId: selection.dependentTopicId,
          );
    } on TopicGraphValidationException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjectsState = ref.watch(subjectsControllerProvider);
    final graphState = ref.watch(topicGraphControllerProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Learning path'),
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
                  child: subjectsState.when(
                    loading: _loading,
                    error: (error, stackTrace) => _error(
                      'Subjects could not be loaded.',
                      () => ref.invalidate(subjectsControllerProvider),
                    ),
                    data: (subjects) {
                      if (subjects.isEmpty) return const _NoSubjects();
                      final subjectId = _effectiveSubjectId(subjects);
                      return graphState.when(
                        loading: _loading,
                        error: (error, stackTrace) => _error(
                          'The topic graph could not be loaded.',
                          () => ref.invalidate(topicGraphControllerProvider),
                        ),
                        data: (graph) => _buildWorkspace(
                          subjects: subjects,
                          selectedSubjectId: subjectId,
                          graph: graph,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkspace({
    required List<StudySubject> subjects,
    required String selectedSubjectId,
    required TopicGraphState graph,
  }) {
    final topics = [
      for (final topic in graph.topics)
        if (topic.subjectId == selectedSubjectId) topic,
    ];
    final dependencies = [
      for (final dependency in graph.dependencies)
        if (dependency.subjectId == selectedSubjectId) dependency,
    ];
    final controller = ref.read(topicGraphControllerProvider.notifier);
    final path = controller.learningPath(selectedSubjectId);
    final bfs = path.isEmpty
        ? <StudyTopic>[]
        : controller.breadthFirst(selectedSubjectId, path.first.id);
    final dfs = path.isEmpty
        ? <StudyTopic>[]
        : controller.depthFirst(selectedSubjectId, path.first.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Build your study order',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Choose what must be learned first, and StudyFlow will arrange '
          'your topics in the right order.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 320,
              child: DropdownButtonFormField<String>(
                initialValue: selectedSubjectId,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  prefixIcon: Icon(Icons.auto_stories_outlined),
                ),
                items: [
                  for (final subject in subjects)
                    DropdownMenuItem(
                      value: subject.id,
                      child: Text(subject.name),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedSubjectId = value);
                  }
                },
              ),
            ),
            FilledButton.icon(
              key: const Key('addTopicButton'),
              onPressed: () => _addTopic(selectedSubjectId),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add topic'),
            ),
            OutlinedButton.icon(
              onPressed: topics.length < 2
                  ? null
                  : () => _connectTopics(selectedSubjectId, topics),
              icon: const Icon(Icons.add_link_rounded),
              label: const Text('Set learning order'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final pathView = LearningPathView(topics: path);
            final details = Column(
              children: [
                _TopicsCard(topics: topics),
                const SizedBox(height: AppSpacing.xl),
                _DependenciesCard(
                  dependencies: dependencies,
                  topics: topics,
                  onRemove: controller.removeDependency,
                ),
                const SizedBox(height: AppSpacing.xl),
                _TraversalCard(bfs: bfs, dfs: dfs),
              ],
            );
            if (constraints.maxWidth < 860) {
              return Column(
                children: [
                  pathView,
                  const SizedBox(height: AppSpacing.xl),
                  details,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: pathView),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 4, child: details),
              ],
            );
          },
        ),
      ],
    );
  }

  String _effectiveSubjectId(List<StudySubject> subjects) {
    final selected = _selectedSubjectId ?? widget.initialSubjectId;
    for (final subject in subjects) {
      if (subject.id == selected) return subject.id;
    }
    return subjects.first.id;
  }

  Widget _loading() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(56),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _error(String message, VoidCallback onRetry) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message)),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _NoSubjects extends StatelessWidget {
  const _NoSubjects();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.auto_stories_outlined, size: 52),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Create a subject first',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Topics and prerequisites belong inside a subject.'),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: () => context.go(AppRoutes.subjects),
                child: const Text('Go to subjects'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicsCard extends StatelessWidget {
  const _TopicsCard({required this.topics});

  final List<StudyTopic> topics;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Topic bank', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            if (topics.isEmpty)
              const Text('No topics added yet.')
            else
              for (final topic in topics)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Text('${topic.difficulty}')),
                  title: Text(topic.title),
                  subtitle: Text(
                    '${topic.estimatedMinutes} min • '
                    '${topic.confidence}% confidence',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _DependenciesCard extends StatelessWidget {
  const _DependenciesCard({
    required this.dependencies,
    required this.topics,
    required this.onRemove,
  });

  final List<TopicDependency> dependencies;
  final List<StudyTopic> topics;
  final Future<void> Function(TopicDependency) onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Topics to learn first',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'These connections make sure you study the basics before '
              'moving to the next topic.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (dependencies.isEmpty)
              const Text('No learning-order connections yet.')
            else
              for (final dependency in dependencies)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_tree_rounded),
                  title: Text(
                    'Learn ${_title(dependency.prerequisiteTopicId)} before '
                    '${_title(dependency.dependentTopicId)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove learning-order connection',
                    onPressed: () => onRemove(dependency),
                    icon: const Icon(Icons.link_off_rounded),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  String _title(String id) {
    for (final topic in topics) {
      if (topic.id == id) return topic.title;
    }
    return 'Unknown topic';
  }
}

class _TraversalCard extends StatelessWidget {
  const _TraversalCard({required this.bfs, required this.dfs});

  final List<StudyTopic> bfs;
  final List<StudyTopic> dfs;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How StudyFlow checks your path',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'StudyFlow checks the topic connections in two ways to make '
              'sure every topic can be reached.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _trace(
              context,
              'Level-by-level check',
              'Checks the nearest connected topics first.',
              bfs,
            ),
            const SizedBox(height: AppSpacing.lg),
            _trace(
              context,
              'One-path-at-a-time check',
              'Follows one learning path before checking another.',
              dfs,
            ),
            const SizedBox(height: AppSpacing.md),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
              title: const Text('Technical details'),
              children: const [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Uses breadth-first search (BFS) and depth-first search '
                    '(DFS). Both run in O(V + E) time.',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _trace(
    BuildContext context,
    String label,
    String explanation,
    List<StudyTopic> topics,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          explanation,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: topics.isEmpty
              ? [const Text('Add a topic to begin checking the path.')]
              : [for (final topic in topics) Chip(label: Text(topic.title))],
        ),
      ],
    );
  }
}
