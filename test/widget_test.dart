import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/app/bootstrap.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/core/sync/study_data_sync_service.dart';
import 'package:studyflow_ai/features/authentication/data/firebase_account_repository.dart';
import 'package:studyflow_ai/features/authentication/data/local_account_repository.dart';
import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';
import 'package:studyflow_ai/features/authentication/domain/repositories/account_repository.dart';
import 'package:studyflow_ai/features/onboarding/presentation/widgets/first_login_guide.dart';

class _MemoryOnboardingStore implements OnboardingStore {
  final _completedUsers = <String>{};

  @override
  bool isComplete(String userId) => _completedUsers.contains(userId);

  @override
  void markComplete(String userId) => _completedUsers.add(userId);
}

class _MemoryAccountRepository implements AccountRepository {
  final _accounts = <String, ({AuthenticatedUser user, String password})>{};
  AuthenticatedUser? _currentUser;

  @override
  Future<AuthenticatedUser?> restoreSession() async => _currentUser;

  @override
  Future<AuthenticatedUser> authenticate({
    required String email,
    required String password,
  }) async {
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null) {
      throw const LocalAuthException(
        'No account found. Create an account first.',
      );
    }
    if (account.password != password) {
      throw const LocalAuthException('Incorrect password. Try again.');
    }
    return _currentUser = account.user;
  }

  @override
  Future<AuthenticatedUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_accounts.containsKey(normalizedEmail)) {
      throw const LocalAuthException(
        'An account with this email already exists.',
      );
    }
    final user = AuthenticatedUser(
      id: normalizedEmail,
      displayName: displayName.trim(),
      email: normalizedEmail,
    );
    _accounts[normalizedEmail] = (user: user, password: password);
    return _currentUser = user;
  }

  @override
  Future<void> signOut() async => _currentUser = null;
}

class _MemoryStudyDataSyncService implements StudyDataSync {
  final startModes = <SyncStartMode>[];

  @override
  Future<void> startForUser(String uid, {required SyncStartMode mode}) {
    startModes.add(mode);
    return Future<void>.value();
  }

  @override
  Future<void> stop() async {}
}

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('studyflow-test-');
    Hive.init(hiveDirectory.path);
    await Hive.openBox<dynamic>(HiveBoxes.subjects);
    await Hive.openBox<dynamic>(HiveBoxes.topics);
    await Hive.openBox<dynamic>(HiveBoxes.topicDependencies);
    await Hive.openBox<dynamic>(HiveBoxes.tasks);
    await Hive.openBox<dynamic>(HiveBoxes.settings);
    await Hive.openBox<dynamic>(HiveBoxes.users);
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  testWidgets('guards the app with the sign-in screen', (tester) async {
    final accountRepository = _MemoryAccountRepository();
    final syncService = _MemoryStudyDataSyncService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingStoreProvider.overrideWithValue(_MemoryOnboardingStore()),
          accountRepositoryProvider.overrideWithValue(accountRepository),
          studyDataSyncProvider.overrideWithValue(syncService),
        ],
        child: const StudyFlowBootstrap(),
      ),
    );
    expect(find.byKey(const Key('deepLinkLaunchScreen')), findsOneWidget);
    final launchImage = tester.widget<Image>(find.byType(Image));
    expect(
      (launchImage.image as AssetImage).assetName,
      'assets/branding/studyflow_launch.png',
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Powered by DeepLink'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'missing@university.edu',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'Study1234');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pumpAndSettle();
    expect(
      find.text('No account found. Create an account first.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your space'), findsOneWidget);
    expect(
      find.text('No account found. Create an account first.'),
      findsNothing,
    );

    await tester.enterText(find.byKey(const Key('nameField')), 'New Student');
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'new@student.edu',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'Study1234');
    await tester.tap(find.byKey(const Key('registerButton')));
    await tester.pumpAndSettle();
    expect(syncService.startModes, [SyncStartMode.freshAccount]);
    await tester.tap(find.byKey(const Key('skipOnboardingButton')));
    await tester.pumpAndSettle();
    GoRouter.of(
      tester.element(find.text('Weekly focus')),
    ).go(AppRoutes.subjects);
    await tester.pumpAndSettle();
    expect(find.text('Your subjects'), findsOneWidget);
    expect(find.text('english'), findsNothing);
  });

  testWidgets('validates and completes the demo sign-in flow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final onboardingStore = _MemoryOnboardingStore();
    final accountRepository = _MemoryAccountRepository();
    final syncService = _MemoryStudyDataSyncService();
    await accountRepository.register(
      displayName: 'Student',
      email: 'student@university.edu',
      password: 'Study1234',
    );
    await accountRepository.signOut();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingStoreProvider.overrideWithValue(onboardingStore),
          accountRepositoryProvider.overrideWithValue(accountRepository),
          studyDataSyncProvider.overrideWithValue(syncService),
        ],
        child: const StudyFlowBootstrap(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pump();
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'student@university.edu',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'Study1234');
    await tester.tap(find.byKey(const Key('signInButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(syncService.startModes, [SyncStartMode.migrateLegacy]);
    expect(find.text('Your first StudyFlow session'), findsOneWidget);
    expect(find.byKey(const Key('skipOnboardingButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('skipOnboardingButton')));
    await tester.pumpAndSettle();

    expect(find.text('Your first StudyFlow session'), findsNothing);
    expect(find.text('Weekly focus'), findsOneWidget);
    expect(find.text("Today's plan"), findsOneWidget);
    expect(find.text('Subject progress'), findsOneWidget);
    expect(find.text('Powered by DeepLink'), findsWidgets);
    expect(find.byTooltip('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      MediaQuery.sizeOf(tester.element(find.text('Weekly focus'))).width,
      390,
    );

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mobileMore:/learning-path')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('mobileMore:/analytics')), findsOneWidget);
    expect(find.byKey(const ValueKey('mobileMore:/settings')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('mobileMore:/settings')));
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(find.text('Make StudyFlow yours'), findsOneWidget);
    expect(tester.getSize(find.text('System')).height, lessThan(30));
    expect(tester.takeException(), isNull);

    expect(onboardingStore.isComplete('student@university.edu'), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
