import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/algorithms/custom_merge_sort.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/tasks/presentation/widgets/study_task_card.dart';
import 'package:studyflow_ai/features/tasks/presentation/widgets/task_form_dialog.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// Task status filters available in the manager.
enum TaskViewFilter {
  /// Shows pending and completed tasks.
  all,

  /// Shows only actionable tasks.
  pending,

  /// Shows only completed tasks.
  completed,
}

/// Merge-sort orderings available in the manager.
enum TaskSortOption {
  /// Lowest min-heap score first.
  priority,

  /// Earliest deadline first.
  deadline,

  /// Highest difficulty first.
  difficulty,

  /// Alphabetical task title.
  title,
}

/// Responsive persisted task-management workspace.
class TaskManagerScreen extends ConsumerStatefulWidget {
  /// Creates the task manager.
  const TaskManagerScreen({super.key});

  @override
  ConsumerState<TaskManagerScreen> createState() => _TaskManagerScreenState();
}

class _TaskManagerScreenState extends ConsumerState<TaskManagerScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  TaskViewFilter _filter = TaskViewFilter.all;
  TaskSortOption _sort = TaskSortOption.priority;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openTaskForm({
    required List<StudySubject> subjects,
    required List<StudyTopic> topics,
    StudyTask? task,
  }) async {
    final draft = await showDialog<TaskDraft>(
      context: context,
      builder: (context) =>
          TaskFormDialog(subjects: subjects, topics: topics, task: task),
    );
    if (draft == null) return;
    final controller = ref.read(taskManagerControllerProvider.notifier);
    if (task == null) {
      await controller.create(draft);
    } else {
      await controller.updateTask(task, draft);
    }
  }

  Future<void> _archive(StudyTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive task?'),
        content: Text(
          '${task.title} will be hidden but kept in local storage. '
          'You can immediately undo this action.',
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
      await ref.read(taskManagerControllerProvider.notifier).archive(task);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsControllerProvider);
    final topics = ref.watch(topicGraphControllerProvider);
    final tasks = ref.watch(taskManagerControllerProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Tasks'),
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
                  child: subjects.when(
                    loading: _loading,
                    error: (error, stackTrace) => _error(
                      () => ref.invalidate(subjectsControllerProvider),
                    ),
                    data: (subjectList) {
                      if (subjectList.isEmpty) {
                        return const _NoSubjectsForTasks();
                      }
                      return topics.when(
                        loading: _loading,
                        error: (error, stackTrace) => _error(
                          () => ref.invalidate(topicGraphControllerProvider),
                        ),
                        data: (topicGraph) => tasks.when(
                          loading: _loading,
                          error: (error, stackTrace) => _error(
                            () => ref.invalidate(taskManagerControllerProvider),
                          ),
                          data: (taskState) => _workspace(
                            subjects: subjectList,
                            topics: topicGraph.topics,
                            taskState: taskState,
                          ),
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

  Widget _workspace({
    required List<StudySubject> subjects,
    required List<StudyTopic> topics,
    required TaskManagerState taskState,
  }) {
    final controller = ref.read(taskManagerControllerProvider.notifier);
    final visibleTasks = _visibleTasks(taskState.tasks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final title = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan and prioritize',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Every pending task is scored and inserted into the custom '
                  'min heap automatically.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            );
            final actions = Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Undo',
                  onPressed: taskState.canUndo ? controller.undo : null,
                  icon: const Icon(Icons.undo_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'Redo',
                  onPressed: taskState.canRedo ? controller.redo : null,
                  icon: const Icon(Icons.redo_rounded),
                ),
                FilledButton.icon(
                  key: const Key('addTaskButton'),
                  onPressed: () =>
                      _openTaskForm(subjects: subjects, topics: topics),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add task'),
                ),
              ],
            );
            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const SizedBox(height: AppSpacing.lg),
                  actions,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: title),
                const SizedBox(width: AppSpacing.lg),
                actions,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        _RecommendationCard(
          task: taskState.recommendedTask,
          subjectName: taskState.recommendedTask == null
              ? null
              : _subjectName(taskState.recommendedTask!.subjectId, subjects),
        ),
        const SizedBox(height: AppSpacing.xl),
        _TaskToolbar(
          searchController: _searchController,
          query: _query,
          filter: _filter,
          sort: _sort,
          onSearchChanged: (value) =>
              setState(() => _query = value.trim().toLowerCase()),
          onClearSearch: () {
            _searchController.clear();
            setState(() => _query = '');
          },
          onFilterChanged: (value) => setState(() => _filter = value),
          onSortChanged: (value) => setState(() => _sort = value),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (visibleTasks.isEmpty)
          const _NoTasks()
        else
          for (final task in visibleTasks) ...[
            StudyTaskCard(
              task: task,
              subjectName: _subjectName(task.subjectId, subjects),
              topicName: _topicName(task.topicId, topics),
              onToggleCompleted: () => controller.toggleCompleted(task),
              onEdit: () =>
                  _openTaskForm(subjects: subjects, topics: topics, task: task),
              onArchive: () => _archive(task),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        const SizedBox(height: AppSpacing.md),
        _HeapInspector(state: taskState),
      ],
    );
  }

  List<StudyTask> _visibleTasks(List<StudyTask> tasks) {
    final filtered = [
      for (final task in tasks)
        if (_matchesFilter(task) && _matchesSearch(task)) task,
    ];
    return customMergeSort(filtered, _compareTasks);
  }

  bool _matchesFilter(StudyTask task) {
    return switch (_filter) {
      TaskViewFilter.all => true,
      TaskViewFilter.pending => task.status == StudyTaskStatus.pending,
      TaskViewFilter.completed => task.status == StudyTaskStatus.completed,
    };
  }

  bool _matchesSearch(StudyTask task) {
    return _query.isEmpty ||
        task.title.toLowerCase().contains(_query) ||
        task.description.toLowerCase().contains(_query);
  }

  int _compareTasks(StudyTask first, StudyTask second) {
    return switch (_sort) {
      TaskSortOption.priority => first.priorityScore.compareTo(
        second.priorityScore,
      ),
      TaskSortOption.deadline => first.deadline.compareTo(second.deadline),
      TaskSortOption.difficulty => second.difficulty.compareTo(
        first.difficulty,
      ),
      TaskSortOption.title => first.title.toLowerCase().compareTo(
        second.title.toLowerCase(),
      ),
    };
  }

  String _subjectName(String id, List<StudySubject> subjects) {
    for (final subject in subjects) {
      if (subject.id == id) return subject.name;
    }
    return 'Unknown subject';
  }

  String? _topicName(String? id, List<StudyTopic> topics) {
    if (id == null) return null;
    for (final topic in topics) {
      if (topic.id == id) return topic.title;
    }
    return null;
  }

  Widget _loading() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(56),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _error(VoidCallback retry) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.error_outline_rounded),
        title: const Text('Task data could not be loaded.'),
        trailing: TextButton(onPressed: retry, child: const Text('Retry')),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.task, required this.subjectName});

  final StudyTask? task;
  final String? subjectName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.65)!,
          ],
        ),
      ),
      child: task == null
          ? Text(
              'No pending tasks. Your recommendation queue is clear.',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: scheme.onPrimary),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MIN-HEAP PEEK • STUDY NEXT',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  task!.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$subjectName • ${task!.estimatedMinutes} min • '
                  'score ${task!.priorityScore.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
    );
  }
}

class _TaskToolbar extends StatelessWidget {
  const _TaskToolbar({
    required this.searchController,
    required this.query,
    required this.filter,
    required this.sort,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterChanged,
    required this.onSortChanged,
  });

  final TextEditingController searchController;
  final String query;
  final TaskViewFilter filter;
  final TaskSortOption sort;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<TaskViewFilter> onFilterChanged;
  final ValueChanged<TaskSortOption> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search tasks',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        SegmentedButton<TaskViewFilter>(
          segments: const [
            ButtonSegment(value: TaskViewFilter.all, label: Text('All')),
            ButtonSegment(
              value: TaskViewFilter.pending,
              label: Text('Pending'),
            ),
            ButtonSegment(value: TaskViewFilter.completed, label: Text('Done')),
          ],
          selected: {filter},
          onSelectionChanged: (selection) => onFilterChanged(selection.single),
        ),
        SizedBox(
          width: 210,
          child: DropdownButtonFormField<TaskSortOption>(
            initialValue: sort,
            decoration: const InputDecoration(
              labelText: 'Merge sort by',
              prefixIcon: Icon(Icons.sort_rounded),
            ),
            items: const [
              DropdownMenuItem(
                value: TaskSortOption.priority,
                child: Text('Priority'),
              ),
              DropdownMenuItem(
                value: TaskSortOption.deadline,
                child: Text('Deadline'),
              ),
              DropdownMenuItem(
                value: TaskSortOption.difficulty,
                child: Text('Difficulty'),
              ),
              DropdownMenuItem(
                value: TaskSortOption.title,
                child: Text('Title'),
              ),
            ],
            onChanged: (value) {
              if (value != null) onSortChanged(value);
            },
          ),
        ),
      ],
    );
  }
}

class _HeapInspector extends StatelessWidget {
  const _HeapInspector({required this.state});

  final TaskManagerState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        leading: Icon(
          state.heapInvariantsValid
              ? Icons.verified_rounded
              : Icons.warning_rounded,
        ),
        title: const Text('Integrated min-heap inspector'),
        subtitle: Text(
          '${state.heapLevelOrder.length} pending nodes • '
          'level-order array • ${state.heapInvariantsValid ? 'valid' : 'invalid'}',
        ),
        children: [
          if (state.heapLevelOrder.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text('No pending task nodes.'),
            )
          else
            for (var index = 0; index < state.heapLevelOrder.length; index++)
              ListTile(
                leading: CircleAvatar(child: Text('$index')),
                title: Text(state.heapLevelOrder[index].value.title),
                subtitle: Text(
                  index == 0 ? 'root' : 'parent ${(index - 1) ~/ 2}',
                ),
                trailing: Text(
                  state.heapLevelOrder[index].priority.toStringAsFixed(1),
                ),
              ),
        ],
      ),
    );
  }
}

class _NoTasks extends StatelessWidget {
  const _NoTasks();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.task_alt_rounded, size: 48),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No tasks in this view',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Add a task or change the active filters.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSubjectsForTasks extends StatelessWidget {
  const _NoSubjectsForTasks();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.auto_stories_outlined, size: 48),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Create a subject first',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text('Every task must belong to a subject.'),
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
