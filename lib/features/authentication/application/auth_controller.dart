import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/sync/study_data_sync_service.dart';
import 'package:studyflow_ai/features/authentication/data/firebase_account_repository.dart';
import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';
import 'package:studyflow_ai/features/authentication/domain/repositories/account_repository.dart';

/// Exposes the current authentication session to routing and presentation.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthenticatedUser?>(
      AuthController.new,
    );

/// Coordinates cloud account registration, authentication, and data sync.
class AuthController extends AsyncNotifier<AuthenticatedUser?> {
  @override
  Future<AuthenticatedUser?> build() async {
    final user = await ref.read(accountRepositoryProvider).restoreSession();
    if (user != null) {
      await _startSync(user.id, mode: SyncStartMode.restore);
    }
    return user;
  }

  /// Creates a cloud session for an existing student.
  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref
          .read(accountRepositoryProvider)
          .authenticate(email: email, password: password);
      await _startSync(user.id, mode: SyncStartMode.migrateLegacy);
      return user;
    });
    if (state.hasValue && state.value != null) {
      invalidateStudyDataProviders(ref);
    }
  }

  /// Creates a cloud account and immediately starts its session.
  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final user = await ref
          .read(accountRepositoryProvider)
          .register(displayName: displayName, email: email, password: password);
      await _startSync(user.id, mode: SyncStartMode.freshAccount);
      return user;
    });
    if (state.hasValue && state.value != null) {
      invalidateStudyDataProviders(ref);
    }
  }

  /// Ends the cloud session while retaining an offline cache on this device.
  Future<void> signOut() async {
    await ref.read(studyDataSyncProvider).stop();
    await ref.read(accountRepositoryProvider).signOut();
    state = const AsyncData(null);
    invalidateStudyDataProviders(ref);
  }

  /// Clears a form error before moving between authentication screens.
  void clearError() {
    if (state.hasError) state = const AsyncData(null);
  }

  Future<void> _startSync(String userId, {required SyncStartMode mode}) async {
    try {
      await ref.read(studyDataSyncProvider).startForUser(userId, mode: mode);
    } on FirebaseException catch (error) {
      throw AuthFailure(
        'Signed in, but cloud sync failed (${error.code}). Try again.',
      );
    } catch (_) {
      throw const AuthFailure(
        'Signed in, but cloud sync could not start. Try again.',
      );
    }
  }
}
