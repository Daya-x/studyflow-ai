import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/analytics/application/analytics_provider.dart';

/// Displays task completion by subject.
class SubjectCompletionChart extends StatelessWidget {
  /// Creates the subject completion chart.
  const SubjectCompletionChart({required this.subjects, super.key});

  /// Ranked subject metrics.
  final List<SubjectAnalytics> subjects;

  @override
  Widget build(BuildContext context) {
    final visible = subjects.take(6).toList();
    final scheme = Theme.of(context).colorScheme;
    return _ChartCard(
      title: 'Completion by subject',
      subtitle: 'Completed task percentage',
      child: SizedBox(
        height: 250,
        child: visible.isEmpty
            ? const _EmptyChart()
            : BarChart(
                BarChartData(
                  maxY: 100,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 25,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: scheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= visible.length) {
                            return const SizedBox.shrink();
                          }
                          final name = visible[index].name;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              name.length > 8 ? name.substring(0, 8) : name,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var index = 0; index < visible.length; index++)
                      BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: visible[index].completionRate * 100,
                            width: 18,
                            borderRadius: BorderRadius.circular(6),
                            color: Color(visible[index].colorValue),
                          ),
                        ],
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 450),
              ),
      ),
    );
  }
}

/// Displays pending study minutes by deadline over seven days.
class DeadlineForecastChart extends StatelessWidget {
  /// Creates a deadline forecast.
  const DeadlineForecastChart({required this.load, super.key});

  /// Seven ordered days of pending workload.
  final List<DeadlineLoad> load;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    var maximum = 60;
    for (final day in load) {
      if (day.pendingMinutes > maximum) maximum = day.pendingMinutes;
    }
    return _ChartCard(
      title: '7-day deadline forecast',
      subtitle: 'Pending estimated minutes',
      child: SizedBox(
        height: 250,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: load.isEmpty ? 6 : (load.length - 1).toDouble(),
            minY: 0,
            maxY: (maximum * 1.2).toDouble(),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: maximum / 3,
              getDrawingHorizontalLine: (value) =>
                  FlLine(color: scheme.outlineVariant.withValues(alpha: 0.35)),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= load.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _weekday(load[index].date.weekday),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var index = 0; index < load.length; index++)
                    FlSpot(
                      index.toDouble(),
                      load[index].pendingMinutes.toDouble(),
                    ),
                ],
                isCurved: true,
                color: scheme.primary,
                barWidth: 4,
                dotData: FlDotData(show: true),
                belowBarData: BarAreaData(
                  show: true,
                  color: scheme.primary.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 450),
        ),
      ),
    );
  }

  String _weekday(int value) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[value - 1];
  }
}

/// Displays the pending priority-band distribution.
class PriorityDistributionChart extends StatelessWidget {
  /// Creates the priority distribution chart.
  const PriorityDistributionChart({
    required this.urgent,
    required this.medium,
    required this.later,
    super.key,
  });

  /// Urgent pending task count.
  final int urgent;

  /// Medium pending task count.
  final int medium;

  /// Later pending task count.
  final int later;

  @override
  Widget build(BuildContext context) {
    final total = urgent + medium + later;
    final scheme = Theme.of(context).colorScheme;
    return _ChartCard(
      title: 'Priority distribution',
      subtitle: 'Pending min-heap score bands',
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 52,
                sectionsSpace: 3,
                sections: total == 0
                    ? [
                        PieChartSectionData(
                          value: 1,
                          color: scheme.surfaceContainerHighest,
                          showTitle: false,
                          radius: 28,
                        ),
                      ]
                    : [
                        PieChartSectionData(
                          value: urgent.toDouble(),
                          color: scheme.error,
                          showTitle: false,
                          radius: 30,
                        ),
                        PieChartSectionData(
                          value: medium.toDouble(),
                          color: Colors.orange,
                          showTitle: false,
                          radius: 30,
                        ),
                        PieChartSectionData(
                          value: later.toDouble(),
                          color: scheme.primary,
                          showTitle: false,
                          radius: 30,
                        ),
                      ],
              ),
              duration: const Duration(milliseconds: 450),
            ),
          ),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              _Legend(color: scheme.error, label: 'Urgent $urgent'),
              _Legend(color: Colors.orange, label: 'Medium $medium'),
              _Legend(color: scheme.primary, label: 'Later $later'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            child,
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _EmptyChart extends StatelessWidget {
  const _EmptyChart();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('No persisted data yet.'));
  }
}
