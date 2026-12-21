// ============================================================================
// providers/auth_provider.dart — ESTADO DA AUTENTICAÇÃO
// Guarda o utilizador atual e se há um pedido a decorrer (isLoading).
// Os ecrãs usam context.read/watch<AuthProvider>() em vez de chamar o
// AuthService diretamente.
// Depois de cada login, cria o perfil em users/{uid} no Firestore
// (só da primeira vez).
// Também guarda o token FCM (push) no users/{uid}, a cada login.
// ============================================================================

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/native_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final NativeService _nativeService = NativeService();

  StreamSubscription<User?>? _subscription;
  User? _user;
  bool _isLoading = false;
  double? _uploadProgress; // null = sem upload a decorrer; 0.0 a 1.0

  AuthProvider() {
    _user = _authService.currentUser;
    // Sessão guardada (a app abriu já com login): atualiza o token FCM
    if (_user != null) _saveFcmToken(_user!.uid);
    // Sempre que o utilizador muda (login, logout, nome), atualiza os ecrãs
    _subscription = _authService.userChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  double? get uploadProgress => _uploadProgress;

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

  // Ao sair, cancela os lembretes (não aparecem ao próximo utilizador)
  Future<void> signOut() async {
    await NotificationService.instance.cancelAll();
    await _authService.signOut();
  }

  // ---------- FOTO DE PERFIL ----------
  // 1. câmara/galeria (já comprimida)  2. upload para o Storage com progresso
  // 3. guarda o URL no Firebase Auth e no Firestore (users/{uid})
  // Devolve false se o utilizador cancelar a escolha da imagem.
  Future<bool> changeProfilePhoto(ImageSource source) async {
    final user = _authService.currentUser;
    if (user == null) return false;

    final file = await _nativeService.pickImage(source);
    if (file == null) return false;

    _uploadProgress = 0;
    notifyListeners();
    try {
      final url = await _storageService.uploadImage(
        StorageService.avatarPath(user.uid),
        file,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners(); // Atualiza a barra de progresso
        },
      );
      if (url == null) return false;
      await _authService.updatePhotoUrl(url);
      await _firestoreService.updateUserPhoto(user.uid, url);
      return true;
    } finally {
      _uploadProgress = null;
      notifyListeners();
    }
  }

  // Remove a foto: apaga o ficheiro do Storage e limpa o URL
  Future<void> removeProfilePhoto() async {
    final user = _authService.currentUser;
    if (user == null) return;
    await _storageService.deleteImage(StorageService.avatarPath(user.uid));
    await _authService.updatePhotoUrl(null);
    await _firestoreService.updateUserPhoto(user.uid, '');
  }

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
    // Só DEPOIS do perfil criado, para não criar o users/{uid} só com o token
    await _saveFcmToken(user.uid);
  }

  // Guarda o token FCM deste dispositivo em users/{uid}
  // (é para este token que o Firebase envia as push)
  Future<void> _saveFcmToken(String uid) async {
    final token = await NotificationService.instance.getToken();
    if (token == null) return;
    try {
      await _firestoreService.saveFcmToken(uid, token);
    } catch (_) {
      // Sem internet: tenta outra vez no próximo login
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
