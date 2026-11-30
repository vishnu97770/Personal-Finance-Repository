import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/session_store.dart';
import '../data/sqlite_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';
import '../domain/password_hasher.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SqliteAuthRepository(ref.watch(appDatabaseProvider), PasswordHasher()),
);

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SessionStore(ref.watch(sharedPreferencesProvider)),
);

/// The signed-in user, or `null` when signed out.
///
/// It is an [AsyncNotifier] because restoring the session at start-up reads
/// the database. The UI shows a splash screen while it is loading.
final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);

/// Just the signed-in user's id. Data providers watch this instead of the
/// whole user, so renaming the user does not reload every transaction.
final currentUserIdProvider = Provider<int?>(
  (ref) => ref.watch(authControllerProvider.select((s) => s.valueOrNull?.id)),
);

class AuthController extends AsyncNotifier<AppUser?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  SessionStore get _session => ref.read(sessionStoreProvider);

  @override
  Future<AppUser?> build() async {
    final session = ref.watch(sessionStoreProvider);
    final repository = ref.watch(authRepositoryProvider);

    final userId = session.userId;
    if (userId != null) {
      final user = await repository.findById(userId);
      if (user == null) await session.clear(); // Account no longer exists.
      return user;
    }

    final legacyEmail = session.legacyEmail;
    if (legacyEmail != null) {
      final user = await repository.findByEmail(legacyEmail);
      if (user != null) {
        await session.save(user.id);
      } else {
        await session.clear();
      }
      return user;
    }
    return null;
  }

  /// Errors (e.g. wrong password) are rethrown for the form to display; the
  /// provider state is only changed on success.
  Future<void> signIn({required String email, required String password}) async {
    final user = await _repository.signIn(email: email, password: password);
    await _session.save(user.id);
    state = AsyncData(user);
  }

  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final user = await _repository.signUp(username: username, email: email, password: password);
    await _session.save(user.id);
    state = AsyncData(user);
  }

  Future<void> updateUsername(String username) async {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(await _repository.updateUsername(current.id, username));
  }

  Future<void> signOut() async {
    await _session.clear();
    state = const AsyncData(null);
  }
}
