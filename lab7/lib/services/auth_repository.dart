import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user.dart';

/// Причини невдачі, які інтерфейс показує користувачу зрозумілим текстом.
enum AuthError {
  invalidCredentials,
  emailInUse,
  invalidEmail,
  weakPassword,
  userDisabled,
  tooManyRequests,
  network,
  requiresRecentLogin,
  wrongCurrentPassword,
  noPasswordProvider,
  googleCanceled,
  operationNotAllowed,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.error, [this.details]);

  final AuthError error;
  final String? details;

  @override
  String toString() => 'AuthFailure($error${details == null ? '' : ', $details'})';
}

/// Уся взаємодія з Firebase Auth зосереджена тут; екрани працюють лише з цим класом.
class AuthRepository {
  AuthRepository({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _googleInit;

  /// Поточний користувач; null — не авторизований. Видає значення одразу після
  /// запуску, тож через нього відновлюється збережений сеанс.
  Stream<AppUser?> get userChanges => _auth.userChanges().map(_toAppUser);

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Future<void> signUp({required String name, required String email, required String password}) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
      });

  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email, password: password));

  Future<void> signInWithGoogle() => _guard(() async {
        await (_googleInit ??= _google.initialize());
        final GoogleSignInAccount account;
        try {
          account = await _google.authenticate();
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled ||
              e.code == GoogleSignInExceptionCode.interrupted) {
            throw const AuthFailure(AuthError.googleCanceled);
          }
          throw AuthFailure(AuthError.unknown, e.description);
        }
        final idToken = account.authentication.idToken;
        // Якщо пошта вже зареєстрована через email/пароль і підтверджена,
        // Firebase прив'язує Google до того самого акаунту (one account per email).
        await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      });

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  /// Зміна пароля з повторною автентифікацією поточним паролем.
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthFailure(AuthError.requiresRecentLogin);
        final hasPassword = user.providerData.any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID);
        if (!hasPassword) throw const AuthFailure(AuthError.noPasswordProvider);
        try {
          await user.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: user.email!, password: currentPassword),
          );
        } on FirebaseAuthException catch (e) {
          if (_isBadCredential(e.code)) throw const AuthFailure(AuthError.wrongCurrentPassword);
          rethrow;
        }
        await user.updatePassword(newPassword);
      });

  /// Прибирає фото з профілю Firebase (наприклад, фото з Google-акаунта).
  Future<void> clearPhotoUrl() => _guard(() async {
        await _auth.currentUser?.updatePhotoURL(null);
        await _auth.currentUser?.reload();
      });

  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {
      // Користувач міг і не входити через Google — це не помилка.
    }
    await _auth.signOut();
  }

  // ---- допоміжне ----

  static AppUser? _toAppUser(User? u) {
    if (u == null) return null;
    final email = u.email ?? '';
    return AppUser(
      uid: u.uid,
      fullName: (u.displayName?.trim().isNotEmpty ?? false) ? u.displayName!.trim() : AppUser.nameFromEmail(email),
      email: email,
      photoUrl: u.photoURL,
      hasPassword: u.providerData.any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID),
    );
  }

  static bool _isBadCredential(String code) =>
      code == 'wrong-password' || code == 'invalid-credential' || code == 'invalid-login-credentials';

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_map(e.code), e.message);
    }
  }

  static AuthError _map(String code) => switch (code) {
        'user-not-found' || 'wrong-password' || 'invalid-credential' || 'invalid-login-credentials' =>
          AuthError.invalidCredentials,
        'email-already-in-use' || 'account-exists-with-different-credential' || 'credential-already-in-use' =>
          AuthError.emailInUse,
        'invalid-email' => AuthError.invalidEmail,
        'weak-password' => AuthError.weakPassword,
        'user-disabled' => AuthError.userDisabled,
        'too-many-requests' => AuthError.tooManyRequests,
        'network-request-failed' => AuthError.network,
        'requires-recent-login' || 'user-token-expired' => AuthError.requiresRecentLogin,
        'operation-not-allowed' => AuthError.operationNotAllowed,
        _ => AuthError.unknown,
      };
}
