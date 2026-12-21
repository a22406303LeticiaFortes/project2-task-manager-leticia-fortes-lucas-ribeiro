// ============================================================================
// services/auth_service.dart — FIREBASE AUTHENTICATION
// Única classe que fala diretamente com o FirebaseAuth: registo, login com
// email ou Google, logout, recuperar password e verificação de email. Converte os erros do
// Firebase em mensagens simples (AppException).
// ============================================================================

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../utils/app_exception.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  // Emite sempre que o utilizador entra ou sai.
  // A sessão fica guardada: ao reabrir a app continua com login feito.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Também emite quando os dados do utilizador mudam (ex.: nome)
  Stream<User?> get userChanges => _auth.userChanges();

  // Assinaturas iguais às do exemplo do enunciado (AuthService)
  Future<UserCredential?> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      // Guarda o nome no próprio utilizador do Firebase Auth
      if (displayName != null && displayName.trim().isNotEmpty) {
        await credential.user?.updateDisplayName(displayName.trim());
      }
      // Envia logo o email de verificação
      await credential.user?.sendEmailVerification();
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  // Login com Google (como no Lab 6).
  // Devolve null se o utilizador fechar a janela do Google.
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // 1. Abre a janela para escolher a conta Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      // 2. Vai buscar os tokens dessa conta
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 3. Cria a credencial do Firebase com esses tokens
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Entra no Firebase com essa credencial
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    } catch (e) {
      throw AppException('Google Sign-In failed. Please try again.');
    }
  }

  // Envia um email com um link para criar uma password nova
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  // Volta a enviar o email de verificação
  Future<void> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  // Vai buscar os dados atualizados do utilizador ao Firebase
  // (ex.: para saber se o email já foi verificado)
  Future<void> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  // Sai do Firebase e também do Google (para poder escolher outra conta)
  // Muda (ou apaga, com null) a foto do utilizador no Firebase Auth
  Future<void> updatePhotoUrl(String? url) async {
    try {
      await _auth.currentUser?.updatePhotoURL(url);
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e));
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // O utilizador não tinha entrado com Google
    }
    await _auth.signOut();
  }


  // Mensagens amigáveis para os códigos de erro do Firebase Auth
  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'The email address is invalid.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using another sign-in method.';
      default:
        return 'Authentication error: ${e.message ?? e.code}';
    }
  }
}
