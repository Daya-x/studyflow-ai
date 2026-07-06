import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';

/// Authentication persistence used by the application layer.
abstract interface class AccountRepository {
  /// Restores the provider-managed session, when one exists.
  Future<AuthenticatedUser?> restoreSession();

  /// Creates a new account and returns its public profile.
  Future<AuthenticatedUser> register({
    required String displayName,
    required String email,
    required String password,
  });

  /// Verifies credentials and returns the matching public profile.
  Future<AuthenticatedUser> authenticate({
    required String email,
    required String password,
  });

  /// Ends the provider-managed session.
  Future<void> signOut();
}

/// A user-facing authentication failure.
class AuthFailure implements Exception {
  /// Creates an authentication failure suitable for showing in a form.
  const AuthFailure(this.message);

  /// Explanation suitable for an authentication form.
  final String message;

  @override
  String toString() => message;
}
