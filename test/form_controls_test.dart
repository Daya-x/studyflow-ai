import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/theme/app_theme.dart';
import 'package:studyflow_ai/features/authentication/presentation/widgets/password_field.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/presentation/widgets/task_form_dialog.dart';

void main() {
  testWidgets('task title remains visible while the field is focused', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final now = DateTime(2026, 7, 3);
    final subject = StudySubject(
      id: 'subject-1',
      name: 'Algorithms',
      description: '',
      colorValue: 0xFF6366F1,
      importance: 3,
      examDate: null,
      createdAt: now,
      updatedAt: now,
      isArchived: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: TaskFormDialog(subjects: [subject], topics: const []),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Task title'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('taskTitleField')),
      'Review graph traversal',
    );
    await tester.pump();

    expect(find.text('Review graph traversal'), findsOneWidget);
    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('taskTitleField')),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.style.color, AppTheme.dark.colorScheme.onSurface);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password eye reflects whether the password is visible', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Study1234');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: PasswordField(
            controller: controller,
            validator: (_) => null,
            textInputAction: TextInputAction.done,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
    var editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('passwordField')),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    editable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('passwordField')),
        matching: find.byType(EditableText),
      ),
    );
    expect(editable.obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
  });
}
