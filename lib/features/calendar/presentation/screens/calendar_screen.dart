import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/calendar/domain/calendar_event.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';

/// Monthly calendar combining task deadlines and subject exams.
class CalendarScreen extends ConsumerStatefulWidget {
  /// Creates the calendar screen.
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _visibleMonth = DateTime(today.year, today.month);
    _selectedDate = DateTime(today.year, today.month, today.day);
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsControllerProvider);
    final tasks = ref.watch(taskManagerControllerProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Calendar'),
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
                    data: (subjectList) => tasks.when(
                      loading: _loading,
                      error: (error, stackTrace) => _error(
                        () => ref.invalidate(taskManagerControllerProvider),
                      ),
                      data: (taskState) {
                        final events = CalendarAgenda.build(
                          subjects: subjectList,
                          tasks: taskState.tasks,
                        );
                        return _calendarContent(events);
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarContent(List<CalendarEvent> events) {
    final selectedEvents = events
        .where((event) => DateUtils.isSameDay(event.date, _selectedDate))
        .toList();
    final monthEvents = events
        .where(
          (event) =>
              event.date.year == _visibleMonth.year &&
              event.date.month == _visibleMonth.month,
        )
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your academic timeline',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '$monthEvents deadlines and exams in ${_monthLabel(_visibleMonth)}.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final calendar = _MonthCard(
              month: _visibleMonth,
              selectedDate: _selectedDate,
              events: events,
              onPrevious: () => _moveMonth(-1),
              onNext: () => _moveMonth(1),
              onToday: _goToToday,
              onSelected: (date) => setState(() => _selectedDate = date),
            );
            final agenda = _AgendaCard(
              date: _selectedDate,
              events: selectedEvents,
            );
            if (constraints.maxWidth < 820) {
              return Column(
                children: [
                  calendar,
                  const SizedBox(height: AppSpacing.xl),
                  agenda,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: calendar),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 2, child: agenda),
              ],
            );
          },
        ),
      ],
    );
  }

  void _moveMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
      _selectedDate = _visibleMonth;
    });
  }

  void _goToToday() {
    final today = DateTime.now();
    setState(() {
      _visibleMonth = DateTime(today.year, today.month);
      _selectedDate = DateTime(today.year, today.month, today.day);
    });
  }

  static Widget _loading() => const Center(
    child: Padding(
      padding: EdgeInsets.all(56),
      child: CircularProgressIndicator(),
    ),
  );

  Widget _error(VoidCallback retry) => Center(
    child: Column(
      children: [
        const Icon(Icons.error_outline_rounded, size: 40),
        const SizedBox(height: AppSpacing.md),
        const Text('Calendar data could not be loaded.'),
        const SizedBox(height: AppSpacing.md),
        FilledButton.tonal(onPressed: retry, child: const Text('Try again')),
      ],
    ),
  );
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.selectedDate,
    required this.events,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selectedDate;
  final List<CalendarEvent> events;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final firstGridDay = month.subtract(
      Duration(days: (month.weekday - DateTime.monday) % 7),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    _monthLabel(month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            TextButton(onPressed: onToday, child: const Text('Today')),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final day in const [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ])
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1,
              ),
              itemCount: 42,
              itemBuilder: (context, index) {
                final date = firstGridDay.add(Duration(days: index));
                final eventCount = events
                    .where((event) => DateUtils.isSameDay(event.date, date))
                    .length;
                final selected = DateUtils.isSameDay(date, selectedDate);
                final today = DateUtils.isSameDay(date, DateTime.now());
                final inMonth = date.month == month.month;
                return Semantics(
                  button: true,
                  selected: selected,
                  label:
                      '${_dayLabel(date)}, $eventCount '
                      '${eventCount == 1 ? 'event' : 'events'}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onSelected(date),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: selected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        border: today
                            ? Border.all(
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              color: inMonth
                                  ? null
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant
                                        .withValues(alpha: 0.45),
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                          if (eventCount > 0)
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 3),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AgendaCard extends StatelessWidget {
  const _AgendaCard({required this.date, required this.events});

  final DateTime date;
  final List<CalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _dayLabel(date),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (events.isEmpty)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event_available_outlined),
                title: Text('Clear day'),
                subtitle: Text('No task deadlines or exams scheduled.'),
              )
            else
              for (final event in events)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Color(
                        event.colorValue,
                      ).withValues(alpha: 0.18),
                      foregroundColor: Color(event.colorValue),
                      child: Icon(
                        event.type == CalendarEventType.exam
                            ? Icons.school_outlined
                            : event.isCompleted
                            ? Icons.task_alt_rounded
                            : Icons.assignment_outlined,
                      ),
                    ),
                    title: Text(
                      event.title,
                      style: TextStyle(
                        decoration: event.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(event.subtitle),
                    trailing: Text(
                      event.type == CalendarEventType.exam ? 'Exam' : 'Task',
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

String _monthLabel(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String _dayLabel(DateTime date) {
  const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
}
