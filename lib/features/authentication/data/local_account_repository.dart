import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';
import 'package:studyflow_ai/features/authentication/domain/repositories/account_repository.dart';

/// A user-facing local authentication failure.
class LocalAuthException extends AuthFailure {
  /// Creates an authentication failure.
  const LocalAuthException(super.message);
}

/// Stores accounts in Hive without persisting plaintext passwords.
class LocalAccountRepository implements AccountRepository {
  /// Creates a repository backed by [box].
  LocalAccountRepository(this.box);

  /// Hive user-account box.
  final Box<dynamic> box;

  static const _hashIterations = 12000;

  @override
  Future<AuthenticatedUser?> restoreSession() async => null;

  @override
  Future<AuthenticatedUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (box.containsKey(normalizedEmail)) {
      throw const LocalAuthException(
        'An account with this email already exists.',
      );
    }

    final salt = _createSalt();
    final user = AuthenticatedUser(
      id: normalizedEmail,
      displayName: displayName.trim(),
      email: normalizedEmail,
    );
    await box.put(normalizedEmail, <String, dynamic>{
      'id': user.id,
      'displayName': user.displayName,
      'email': user.email,
      'passwordSalt': salt,
      'passwordHash': _hashPassword(password, salt),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    return user;
  }

  @override
  Future<AuthenticatedUser> authenticate({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final value = box.get(normalizedEmail);
    if (value is! Map) {
      throw const LocalAuthException(
        'No account found. Create an account first.',
      );
    }

    final record = Map<String, dynamic>.from(value);
    final salt = record['passwordSalt'];
    final expectedHash = record['passwordHash'];
    if (salt is! String ||
        expectedHash is! String ||
        !_constantTimeEquals(_hashPassword(password, salt), expectedHash)) {
      throw const LocalAuthException('Incorrect password. Try again.');
    }

    final displayName = record['displayName'];
    return AuthenticatedUser(
      id: normalizedEmail,
      displayName: displayName is String && displayName.trim().isNotEmpty
          ? displayName.trim()
          : 'Student',
      email: normalizedEmail,
    );
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _createSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(18, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var iteration = 0; iteration < _hashIterations; iteration++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  bool _constantTimeEquals(String actual, String expected) {
    if (actual.length != expected.length) return false;
    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= actual.codeUnitAt(index) ^ expected.codeUnitAt(index);
    }
    return difference == 0;
  }

  @override
  Future<void> signOut() async {}
}
