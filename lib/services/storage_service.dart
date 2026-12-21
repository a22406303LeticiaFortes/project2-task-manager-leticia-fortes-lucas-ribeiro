// ============================================================================
// services/storage_service.dart — FIREBASE STORAGE
// Guarda as imagens em pastas de cada utilizador (como no enunciado):
//   users/{userId}/profile/avatar.jpg        -> foto de perfil
//   users/{userId}/tasks/{taskId}/{data}.jpg -> anexos das tarefas
// Mostra o progresso do upload e converte os erros em AppException.
// ============================================================================

import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../utils/app_exception.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Caminho da foto de perfil (é sempre o mesmo: a nova substitui a antiga)
  static String avatarPath(String userId) => 'users/$userId/profile/avatar.jpg';

  // Pasta dos anexos de uma tarefa
  static String taskFolder(String userId, String taskId) =>
      'users/$userId/tasks/$taskId';

  // Caminho de um anexo novo (nome = data/hora, para não repetir)
  static String newAttachmentPath(String userId, String taskId) =>
      '${taskFolder(userId, taskId)}/${DateTime.now().millisecondsSinceEpoch}.jpg';

  // Envia um ficheiro e devolve o URL de download (para mostrar na UI).
  // onProgress recebe valores de 0.0 a 1.0 (para a barra de progresso).
  Future<String?> uploadImage(
    String path,
    File file, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final ref = _storage.ref(path);
      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      // Ouve o progresso do upload (bytes enviados / total)
      final subscription = uploadTask.snapshotEvents.listen(
        (snapshot) {
          if (snapshot.totalBytes > 0) {
            onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
          }
        },
        onError: (_) {}, // Os erros são tratados no catch abaixo
      );

      final snapshot = await uploadTask;
      await subscription.cancel();
      return await snapshot.ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw AppException(_message(e, 'upload the image'));
    }
  }

  // Apaga um ficheiro pelo caminho (ex.: a foto de perfil)
  Future<void> deleteImage(String path) => _delete(_storage.ref(path));

  // Apaga um ficheiro a partir do URL de download (ex.: um anexo)
  Future<void> deleteImageByUrl(String url) =>
      _delete(_storage.refFromURL(url));

  // Apaga TODOS os ficheiros de uma pasta (ex.: anexos de uma tarefa
  // apagada). Assim não ficam ficheiros "órfãos" no Storage.
  Future<void> deleteFolder(String path) async {
    try {
      final files = await _listAllFiles(_storage.ref(path));
      for (final file in files) {
        await _delete(file);
      }
    } on FirebaseException catch (e) {
      throw AppException(_message(e, 'delete the files'));
    }
  }

  // URLs de todas as imagens do utilizador (exemplo do enunciado)
  Future<List<String>> getUserImages(String userId) async {
    try {
      final files = await _listAllFiles(_storage.ref('users/$userId'));
      return await Future.wait(files.map((file) => file.getDownloadURL()));
    } on FirebaseException catch (e) {
      throw AppException(_message(e, 'load the images'));
    }
  }

  // Lista os ficheiros de uma pasta e das subpastas
  Future<List<Reference>> _listAllFiles(Reference folder) async {
    final result = await folder.listAll();
    final files = <Reference>[...result.items];
    for (final subfolder in result.prefixes) {
      files.addAll(await _listAllFiles(subfolder));
    }
    return files;
  }

  Future<void> _delete(Reference ref) async {
    try {
      await ref.delete();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return; // Já não existia
      throw AppException(_message(e, 'delete the file'));
    }
  }

  // Mensagens simples para os erros do Storage
  String _message(FirebaseException e, String action) {
    switch (e.code) {
      case 'unauthorized':
        return 'You do not have permission to $action.';
      case 'canceled':
        return 'The upload was canceled.';
      case 'retry-limit-exceeded':
        return 'Could not $action. Check your internet connection.';
      default:
        return 'Could not $action: ${e.message ?? e.code}';
    }
  }
}
