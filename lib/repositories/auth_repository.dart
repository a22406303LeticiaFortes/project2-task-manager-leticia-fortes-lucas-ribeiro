// ============================================================================
// repositories/auth_repository.dart — CAMADA DE DADOS DA AUTENTICAÇÃO
// Junta num só sítio tudo o que o AuthProvider precisa sobre o utilizador:
//   - a conta (Firebase Auth, através do AuthService)
//   - o perfil em users/{uid} (Firestore, através do FirestoreService)
// Assim o AuthProvider não sabe de onde vêm os dados: só fala com o
// repositório. Se um dia mudássemos de backend, só os repositórios e os
// services mudavam.
// ============================================================================

import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthRepository {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  // ---------- CONTA (Firebase Auth) ----------
  User? get currentUser => _authService.currentUser;
  Stream<User?> get authStateChanges => _authService.authStateChanges;
  Stream<User?> get userChanges => _authService.userChanges;

  Future<UserCredential?> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) => _authService.signUpWithEmail(email, password, displayName: displayName);

  Future<UserCredential?> signInWithEmail(String email, String password) =>
      _authService.signInWithEmail(email, password);

  Future<UserCredential?> signInWithGoogle() => _authService.signInWithGoogle();

  Future<void> sendPasswordReset(String email) =>
      _authService.sendPasswordReset(email);

  Future<void> sendEmailVerification() => _authService.sendEmailVerification();

  Future<void> reloadUser() => _authService.reloadUser();

  Future<void> signOut() => _authService.signOut();

  // ---------- PERFIL (Firestore: users/{uid}) ----------
  Future<void> createUserProfileIfNeeded(UserModel user) =>
      _firestoreService.createUserProfileIfNeeded(user);

  // A foto fica nos dois sítios: no Firebase Auth e no perfil do Firestore
  Future<void> updatePhoto(String uid, String? url) async {
    await _authService.updatePhotoUrl(url);
    await _firestoreService.updateUserPhoto(uid, url ?? '');
  }

  Future<void> saveFcmToken(String uid, String token) =>
      _firestoreService.saveFcmToken(uid, token);
}
