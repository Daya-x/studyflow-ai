import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/features/authentication/data/local_account_repository.dart';

void main() {
  late Directory hiveDirectory;
  late Box<dynamic> users;
  late LocalAccountRepository repository;

  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp(
      'studyflow-auth-test-',
    );
    Hive.init(hiveDirectory.path);
    users = await Hive.openBox<dynamic>('auth_test_users');
    repository = LocalAccountRepository(users);
  });

  setUp(() async => users.clear());

  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  test('requires registration before an email can sign in', () async {
    await expectLater(
      repository.authenticate(email: 'new@student.edu', password: 'Study1234'),
      throwsA(
        isA<LocalAuthException>().having(
          (error) => error.message,
          'message',
          'No account found. Create an account first.',
        ),
      ),
    );
  });

  test(
    'rejects a wrong password and accepts the registered password',
    () async {
      await repository.register(
        displayName: 'Alex Student',
        email: 'Alex@Student.edu',
        password: 'Correct123',
      );

      await expectLater(
        repository.authenticate(
          email: 'alex@student.edu',
          password: 'Wrong1234',
        ),
        throwsA(
          isA<LocalAuthException>().having(
            (error) => error.message,
            'message',
            'Incorrect password. Try again.',
          ),
        ),
      );

      final user = await repository.authenticate(
        email: 'ALEX@student.edu',
        password: 'Correct123',
      );
      expect(user.displayName, 'Alex Student');
      expect(user.email, 'alex@student.edu');
    },
  );

  test('stores a salted hash and prevents duplicate registration', () async {
    await repository.register(
      displayName: 'Alex Student',
      email: 'alex@student.edu',
      password: 'Correct123',
    );

    final record = Map<String, dynamic>.from(
      users.get('alex@student.edu') as Map,
    );
    expect(record['passwordSalt'], isNotEmpty);
    expect(record['passwordHash'], isNotEmpty);
    expect(record.values, isNot(contains('Correct123')));

    await expectLater(
      repository.register(
        displayName: 'Another Alex',
        email: 'ALEX@student.edu',
        password: 'Another123',
      ),
      throwsA(
        isA<LocalAuthException>().having(
          (error) => error.message,
          'message',
          'An account with this email already exists.',
        ),
      ),
    );
  });
}
