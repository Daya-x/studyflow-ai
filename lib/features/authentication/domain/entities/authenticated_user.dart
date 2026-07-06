/// Represents the signed-in student without depending on Flutter or storage.
class AuthenticatedUser {
  /// Creates an authenticated student.
  const AuthenticatedUser({
    required this.id,
    required this.displayName,
    required this.email,
  });

  /// Stable cloud account identifier.
  final String id;

  /// Name displayed throughout the application.
  final String displayName;

  /// Normalized email address.
  final String email;
}
