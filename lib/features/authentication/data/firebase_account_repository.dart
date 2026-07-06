import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/authentication/data/local_account_repository.dart';
import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';
import 'package:studyflow_ai/features/authentication/domain/repositories/account_repository.dart';

/// Firebase-backed account repository used by StudyFlow releases.
class FirebaseAccountRepository implements AccountRepository {
  /// Creates a repository from Firebase Authentication and Firestore.
  const FirebaseAccountRepository(
    this._auth,
    this._firestore, {
    LocalAccountRepository? legacyAccounts,
  }) : _legacyAccounts = legacyAccounts;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final LocalAccountRepository? _legacyAccounts;

  @override
  Future<AuthenticatedUser?> restoreSession() async {
    final user = _auth.currentUser;
    return user == null ? null : _toAuthenticatedUser(user);
  }

  @override
  Future<AuthenticatedUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not create the account. Try again.');
      }

      final safeDisplayName = displayName.trim();
      await user.updateDisplayName(safeDisplayName);
      await user.reload();
      final refreshedUser = _auth.currentUser ?? user;
      await _firestore.collection('users').doc(refreshedUser.uid).set({
        'displayName': safeDisplayName,
        'email': refreshedUser.email,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return _toAuthenticatedUser(
        refreshedUser,
        fallbackDisplayName: safeDisplayName,
      );
    } on FirebaseAuthException catch (error) {
      if (_legacyAccounts != null &&
          const {
            'invalid-credential',
            'user-not-found',
            'wrong-password',
          }.contains(error.code)) {
        return _migrateLegacyAccount(email: email, password: password);
      }
      throw AuthFailure(_messageFor(error));
    }
  }

  @override
  Future<AuthenticatedUser> authenticate({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Could not sign in. Try again.');
      }
      return _toAuthenticatedUser(user);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AuthenticatedUser> _migrateLegacyAccount({
    required String email,
    required String password,
  }) async {
    try {
      final legacyUser = await _legacyAccounts!.authenticate(
        email: email,
        password: password,
      );
      final credential = await _auth.createUserWithEmailAndPassword(
        email: legacyUser.email,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthFailure('Could not migrate the account. Try again.');
      }
      await firebaseUser.updateDisplayName(legacyUser.displayName);
      await firebaseUser.reload();
      final refreshedUser = _auth.currentUser ?? firebaseUser;
      await _firestore.collection('users').doc(refreshedUser.uid).set({
        'displayName': legacyUser.displayName,
        'email': legacyUser.email,
        'migratedFromLocalAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return _toAuthenticatedUser(
        refreshedUser,
        fallbackDisplayName: legacyUser.displayName,
      );
    } on LocalAuthException {
      throw const AuthFailure('Incorrect email or password.');
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    }
  }

  AuthenticatedUser _toAuthenticatedUser(
    User user, {
    String fallbackDisplayName = 'Student',
  }) {
    final displayName = user.displayName?.trim();
    return AuthenticatedUser(
      id: user.uid,
      displayName: displayName == null || displayName.isEmpty
          ? fallbackDisplayName
          : displayName,
      email: user.email?.trim().toLowerCase() ?? '',
    );
  }

  String _messageFor(FirebaseAuthException error) {
    return switch (error.code) {
      'email-already-in-use' => 'An account with this email already exists.',
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' => 'Use a stronger password with at least 6 characters.',
      'user-disabled' => 'This account has been disabled.',
      'network-request-failed' =>
        'No internet connection. Check your connection and try again.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' => 'Incorrect email or password.',
      'operation-not-allowed' =>
        'Cloud sign-in is not enabled yet. Contact the app administrator.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}

/// Cloud account repository shared by every supported device and browser.
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => FirebaseAccountRepository(
    FirebaseAuth.instance,
    FirebaseFirestore.instance,
    legacyAccounts: LocalAccountRepository(Hive.box<dynamic>(HiveBoxes.users)),
  ),
);
