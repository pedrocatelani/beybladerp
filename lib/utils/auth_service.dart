import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'photo_service.dart';
import 'user_repository.dart';

enum GoogleSignInResult { cancelled, existingUser, newUser }

class AuthService {
  AuthService({FirebaseAuth? auth, UserRepository? users})
    : _auth = auth ?? FirebaseAuth.instance,
      _users = users ?? UserRepository();

  final FirebaseAuth _auth;
  final UserRepository _users;

  static Future<void>? _googleInit;

  User? get currentUser => _auth.currentUser;

  String get currentEmail =>
      (_auth.currentUser?.email ?? '').trim().toLowerCase();

  String get providerLabel {
    final providers = _auth.currentUser?.providerData.map((p) => p.providerId);
    return providers != null && providers.contains('password')
        ? 'E-mail'
        : 'Google';
  }

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(
        email: normalizeEmail(email),
        password: password,
      );

  Future<void> register(String name, String email, String password) async {
    final normalized = normalizeEmail(email);
    final credential = await _auth.createUserWithEmailAndPassword(
      email: normalized,
      password: password,
    );
    final displayName = name.trim();
    await credential.user!.updateDisplayName(displayName);
    await _users.create(normalized, displayName, '');
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: normalizeEmail(email));

  Future<GoogleSignInResult> signInWithGoogle() async {
    try {
      await (_googleInit ??= GoogleSignIn.instance.initialize());
      final account = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
      final result = await _auth.signInWithCredential(credential);
      final email = result.user?.email?.trim().toLowerCase();
      if (email == null || email.isEmpty) throw StateError('sem e-mail');
      return await _users.exists(email)
          ? GoogleSignInResult.existingUser
          : GoogleSignInResult.newUser;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return GoogleSignInResult.cancelled;
      }
      rethrow;
    }
  }

  Future<void> completeProfile(
    String name, {
    required bool useGooglePhoto,
  }) async {
    final user = _auth.currentUser;
    final email = currentEmail;
    if (user == null || email.isEmpty) throw StateError('sem usuário');
    final displayName = name.trim();
    if (displayName != user.displayName) {
      await user.updateDisplayName(displayName);
    }
    final photoUrl = user.photoURL;
    final photo =
        useGooglePhoto && photoUrl != null && photoUrl.isNotEmpty
            ? await downloadPhotoBase64(photoUrl)
            : '';
    await _users.create(email, displayName, photo);
  }

  Future<void> updateDisplayName(String name) async {
    await _auth.currentUser?.updateDisplayName(name);
    await _users.updateName(currentEmail, name);
  }

  Future<void> signOut() async {
    try {
      await (_googleInit ??= GoogleSignIn.instance.initialize());
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
