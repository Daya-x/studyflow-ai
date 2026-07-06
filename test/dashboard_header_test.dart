import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/dashboard/presentation/widgets/dashboard_header.dart';

void main() {
  Widget buildHeader(DateTime currentTime) {
    return MaterialApp(
      home: Scaffold(
        body: DashboardHeader(
          displayName: 'Alex Student',
          completedMinutes: 25,
          goalMinutes: 100,
          currentTime: currentTime,
        ),
      ),
    );
  }

  testWidgets('shows a greeting based on the local time of day', (
    tester,
  ) async {
    await tester.pumpWidget(buildHeader(DateTime(2026, 6, 30, 8)));
    expect(find.text('Good morning, Alex'), findsOneWidget);

    await tester.pumpWidget(buildHeader(DateTime(2026, 6, 30, 14)));
    expect(find.text('Good afternoon, Alex'), findsOneWidget);

    await tester.pumpWidget(buildHeader(DateTime(2026, 6, 30, 18, 43)));
    expect(find.text('Good evening, Alex'), findsOneWidget);
  });
}
