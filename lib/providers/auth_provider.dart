// ============================================================================
// providers/auth_provider.dart — ESTADO DA AUTENTICAÇÃO
// Guarda o utilizador atual e se há um pedido a decorrer (isLoading).
// Os ecrãs usam context.read/watch<AuthProvider>() em vez de chamar o
// AuthService diretamente.
// Depois de cada login, cria o perfil em users/{uid} no Firestore
// (só da primeira vez).
// ============================================================================

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  StreamSubscription<User?>? _subscription;
  User? _user;
  bool _isLoading = false;

  AuthProvider() {
    _user = _authService.currentUser;
    // Sempre que o utilizador muda (login, logout, nome), atualiza os ecrãs
    _subscription = _authService.userChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  User? get user => _user;
  bool get isLoading => _isLoading;

  // Método de login do utilizador, para mostrar no perfil (como no Lab 6)
  String get providerName => _providerNameOf(_user);

  static String _providerNameOf(User? user) {
    for (final provider in user?.providerData ?? []) {
      if (provider.providerId == 'google.com') return 'Google';
      if (provider.providerId == 'password') return 'Email/Password';
    }
    return 'Unknown';
  }

  // Usado pelo AuthWrapper (main.dart) para decidir que ecrã mostrar
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<void> signIn(String email, String password) {
    return _run(() async {
      await _authService.signInWithEmail(email, password);
      await _createProfile();
    });
  }

  Future<void> signUp(String name, String email, String password) {
    return _run(() async {
      await _authService.signUpWithEmail(email, password, displayName: name);
      await _createProfile(displayName: name);
    });
  }

  Future<void> signInWithGoogle() {
    return _run(() async {
      final credential = await _authService.signInWithGoogle();
      // null = o utilizador fechou a janela do Google
      if (credential != null) await _createProfile();
    });
  }

  Future<void> sendPasswordReset(String email) {
    return _run(() => _authService.sendPasswordReset(email));
  }

  Future<void> sendEmailVerification() => _authService.sendEmailVerification();

  // Recarrega o utilizador e avisa os ecrãs (ex.: email já verificado)
  Future<void> reloadUser() async {
    await _authService.reloadUser();
    _user = _authService.currentUser;
    notifyListeners();
  }

  Future<void> signOut() => _authService.signOut();

  // Cria o documento users/{uid} da primeira vez que o utilizador entra
  Future<void> _createProfile({String? displayName}) async {
    final user = _authService.currentUser;
    if (user == null) return;
    try {
      await _firestoreService.createUserProfileIfNeeded(
        UserModel(
          uid: user.uid,
          email: user.email ?? '',
          displayName: displayName ?? user.displayName ?? '',
          photoUrl: user.photoURL ?? '',
          provider: _providerNameOf(user),
          createdAt: DateTime.now(),
        ),
      );
    } catch (_) {
      // Se falhar (ex.: sem internet), o login continua: o perfil é criado
      // no próximo login
    }
  }

  // Liga o isLoading enquanto o pedido decorre (o botão mostra o spinner)
  Future<void> _run(Future<void> Function() action) async {
    _isLoading = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
