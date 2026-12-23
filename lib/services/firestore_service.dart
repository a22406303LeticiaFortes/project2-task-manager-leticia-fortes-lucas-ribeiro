// ============================================================================
// services/firestore_service.dart — CAMADA DE ACESSO A DADOS (Firestore)
// É o ÚNICO ficheiro que fala diretamente com o Firestore.
// Se um dia mudássemos de base de dados, só este ficheiro mudava.
// Cada utilizador tem as SUAS tarefas em users/{userId}/tasks, por isso
// todos os métodos recebem o userId (dados isolados por UID).
// Os erros do Firestore são convertidos em AppException, para os ecrãs
// não dependerem do Firebase.
// ============================================================================

import 'dart:async'; // Para TimeoutException

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; // Para debugPrint

import '../models/project_model.dart';
import '../models/subtask_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import '../utils/app_exception.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Referência à subcoleção de tarefas de UM utilizador:
  // users/{userId}/tasks (cada documento = uma tarefa).
  CollectionReference<Map<String, dynamic>> _tasks(String userId) =>
      _db.collection('users').doc(userId).collection('tasks');

  // Preferências do utilizador: users/{userId}/settings/preferences
  // (a subcoleção "settings" da estrutura do enunciado)
  DocumentReference<Map<String, dynamic>> _preferences(String userId) => _db
      .collection('users')
      .doc(userId)
      .collection('settings')
      .doc('preferences');

  // Projetos do utilizador: users/{userId}/projects
  CollectionReference<Map<String, dynamic>> _projects(String userId) =>
      _db.collection('users').doc(userId).collection('projects');

  // ---------- PERFIL DO UTILIZADOR (users/{userId}) ----------
  // Cria o documento do perfil só da primeira vez (como no Lab 6, Task 6).
  // Se já existir, não mexe (para não apagar dados guardados antes).
  Future<void> createUserProfileIfNeeded(UserModel user) async {
    try {
      final doc = _db.collection('users').doc(user.uid);
      final snapshot = await doc.get();
      if (!snapshot.exists) {
        await doc.set(user.toFirestore());
      }
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // Tempo máximo que esperamos pela confirmação do servidor.
  // Se passar, consideramos que o dispositivo está offline.
  static const Duration _timeout = Duration(seconds: 10);

  // Guarda o URL da foto de perfil no documento users/{userId}
  // (merge: só altera este campo, mantém os outros)
  Future<void> updateUserPhoto(String userId, String photoUrl) async {
    try {
      await _db.collection('users').doc(userId).set({
        'photoUrl': photoUrl,
        // Data da última alteração do perfil (como no Lab 7)
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // Guarda o token FCM do dispositivo no documento users/{userId}
  // (merge: só altera este campo, mantém os outros)
  Future<void> saveFcmToken(String userId, String token) async {
    try {
      await _db.collection('users').doc(userId).set({
        'fcmToken': token,
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // ---------- DEFINIÇÕES (users/{userId}/settings/preferences) ----------
  // Stream: as definições chegam logo e atualizam-se em tempo real
  Stream<Map<String, dynamic>> getSettings(String userId) {
    return _preferences(
      userId,
    ).snapshots().map((snapshot) => snapshot.data() ?? {});
  }

  // merge: só altera os campos enviados (ex.: só o tema)
  Future<bool> saveSettings(String userId, Map<String, dynamic> settings) =>
      _write(_preferences(userId).set(settings, SetOptions(merge: true)));

  // ---------- READ (tempo real) ----------
  // Devolve uma STREAM: sempre que o utilizador cria/edita/apaga uma tarefa,
  // a stream emite a nova lista e a UI atualiza-se sozinha.
  // isCompleted == null -> todas | true -> concluídas | false -> pendentes
  // PAGINAÇÃO: limit = quantas tarefas trazer (o "Load more" aumenta-o).
  Stream<List<Task>> getTasks(
      String userId, {
        bool? isCompleted,
        int limit = AppConstants.pageSize,
      }) {
    Query<Map<String, dynamic>> query;

    if (isCompleted == null) {
      // Todas as tarefas, ordenadas pela data limite no servidor (orderBy).
      // limit traz só uma "página" de tarefas (desempenho e custos).
      query = _tasks(userId).orderBy('dueDate').limit(limit);
    } else {
      // where + orderBy em campos DIFERENTES exige um índice composto no
      // Firestore. Para evitar isso, filtramos no servidor com where e
      // ordenamos a lista localmente (ver sort abaixo).
      query = _tasks(userId)
          .where('completed', isEqualTo: isCompleted)
          .limit(limit);
    }

    // snapshots() = escuta em tempo real.
    // map transforma cada QuerySnapshot numa List<Task>.
    // handleError troca os erros do Firestore por AppException.
    return query.snapshots().handleError((Object error) {
      throw _toAppException(error);
    }).map((snapshot) {
      final tasks = snapshot.docs
          .map((doc) => Task.fromFirestore(doc.data(), doc.id))
          .toList();
      // Ordenação local por data limite (garante a mesma ordem em todos
      // os filtros, mesmo quando a query não tem orderBy).
      tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return tasks;
    });
  }

  // ---------- PESQUISA ----------
  // O Firestore não tem pesquisa de texto completa, por isso pesquisamos
  // pelo INÍCIO do título: todos os titleLower entre "ent" e "ent\uf8ff"
  // (\uf8ff é um carácter "muito alto", que apanha tudo o que começa por "ent").
  Future<List<Task>> searchItems(String userId, String query) async {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return [];
    try {
      final snapshot = await _tasks(userId)
          .orderBy('titleLower')
          .startAt([text])
          .endAt(['$text\uf8ff'])
          .limit(AppConstants.searchLimit)
          .get();
      return snapshot.docs
          .map((doc) => Task.fromFirestore(doc.data(), doc.id))
          .toList();
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // ---------- CREATE ----------
  // add() cria um documento com ID gerado automaticamente pelo Firestore.
  Future<bool> addTask(String userId, Task task) =>
      _write(_tasks(userId).add(task.toFirestore()));

  // ---------- UPDATE ----------
  // update() altera o documento com aquele ID (dá erro se não existir).
  Future<bool> updateTask(String userId, Task task) =>
      _write(_tasks(userId).doc(task.id).update(task.toFirestore()));

  // ---------- DELETE ----------
  Future<bool> deleteTask(String userId, String taskId) =>
      _write(_tasks(userId).doc(taskId).delete());

  // ---------- ANEXOS ----------
  // arrayUnion / arrayRemove alteram só o array, sem reescrever a tarefa
  Future<bool> addAttachment(String userId, String taskId, String url) =>
      _write(
        _tasks(userId).doc(taskId).update({
          'attachments': FieldValue.arrayUnion([url]),
        }),
      );

  Future<bool> removeAttachment(String userId, String taskId, String url) =>
      _write(
        _tasks(userId).doc(taskId).update({
          'attachments': FieldValue.arrayRemove([url]),
        }),
      );

  // ---------- Marcar como concluída / pendente ----------
  // Atualiza APENAS o campo completed (mais eficiente que reescrever tudo).
  Future<bool> toggleComplete(String userId, Task task) => _write(
    _tasks(userId).doc(task.id).update({'completed': !task.isCompleted}),
  );

  // ---------- SUBTAREFAS (TRANSAÇÃO) ----------
  // Marca/desmarca uma subtarefa com uma TRANSAÇÃO:
  //   1. lê a versão MAIS RECENTE da tarefa no servidor
  //   2. inverte a subtarefa
  //   3. atualiza 'completed' (concluída quando TODAS estão feitas)
  // Se outro dispositivo alterar a tarefa ao mesmo tempo, o Firestore
  // repete a transação com os dados novos -> nunca se perdem alterações.
  // Devolve a tarefa atualizada (para o ecrã se atualizar).
  Future<Task> toggleSubtask(
      String userId,
      String taskId,
      String subtaskId,
      ) async {
    final ref = _tasks(userId).doc(taskId);
    try {
      return await _db
          .runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);
        if (!snapshot.exists) {
          throw AppException('This task no longer exists.');
        }
        final task = Task.fromFirestore(snapshot.data()!, snapshot.id);
        final List<Subtask> subtasks = task.subtasks
            .map((s) => s.id == subtaskId ? s.copyWith(done: !s.done) : s)
            .toList();
        final allDone = subtasks.every((s) => s.done);

        transaction.update(ref, {
          'subtasks': subtasks.map((s) => s.toMap()).toList(),
          'completed': allDone,
        });
        return task.copyWith(subtasks: subtasks, isCompleted: allDone);
      })
          .timeout(_timeout);
    } on TimeoutException {
      // As transações precisam do servidor (não funcionam offline)
      throw AppException(
        'You are offline. Subtasks can only be updated with internet.',
      );
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // ---------- TAREFAS COLABORATIVAS ----------
  // Partilhar: acrescenta o email ao array sharedWith da tarefa e guarda
  // quem é o dono (para quem recebe saber de quem é a tarefa).
  // A tarefa continua na subcoleção do DONO: users/{dono}/tasks/{taskId}.
  Future<bool> shareTask(
    String userId,
    String userEmail,
    String taskId,
    String email,
  ) => _write(
    _tasks(userId).doc(taskId).update({
      'sharedWith': FieldValue.arrayUnion([email]),
      'ownerId': userId,
      'ownerEmail': userEmail,
    }),
  );

  // Deixar de partilhar com um email
  Future<bool> unshareTask(String userId, String taskId, String email) =>
      _write(
        _tasks(userId).doc(taskId).update({
          'sharedWith': FieldValue.arrayRemove([email]),
        }),
      );

  // Tarefas que OUTROS utilizadores partilharam comigo, em tempo real.
  // collectionGroup('tasks') pesquisa em TODAS as subcoleções "tasks"
  // (de todos os utilizadores); as regras de segurança só deixam ler as
  // tarefas em que o meu email está no array sharedWith.
  Stream<List<Task>> getSharedTasks(String email) {
    return _db
        .collectionGroup('tasks')
        .where('sharedWith', arrayContains: email)
        .snapshots()
        .handleError((Object error) {
          // Na 1.ª vez o Firestore pede um índice: o link aparece no Run
          debugPrint('Shared tasks error: $error');
          throw _toAppException(error);
        })
        .map((snapshot) {
          final tasks = snapshot.docs
              .map((doc) => Task.fromFirestore(doc.data(), doc.id))
              .toList();
          tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
          return tasks;
        });
  }

  // Quem recebeu a tarefa pode marcá-la como concluída/pendente.
  // Só altera o campo completed (é o único que as regras deixam mudar).
  Future<bool> toggleSharedComplete(Task task) => _write(
    _tasks(task.ownerId!).doc(task.id).update({'completed': !task.isCompleted}),
  );

  // ---------- PROJETOS ----------
  // Lista de projetos em tempo real, ordenada pelo nome
  Stream<List<Project>> getProjects(String userId) {
    return _projects(userId)
        .orderBy('name')
        .snapshots()
        .handleError((Object error) {
      throw _toAppException(error);
    })
        .map(
          (snapshot) => snapshot.docs
          .map((doc) => Project.fromFirestore(doc.data(), doc.id))
          .toList(),
    );
  }

  Future<bool> addProject(String userId, Project project) =>
      _write(_projects(userId).add(project.toFirestore()));

  // Apagar um projeto com um BATCH WRITE (várias operações de uma vez):
  //   1. apaga o documento do projeto
  //   2. tira o projectId de todas as tarefas desse projeto
  // O batch é atómico: ou são feitas TODAS as operações ou nenhuma,
  // por isso nunca ficam tarefas a apontar para um projeto apagado.
  Future<bool> deleteProject(String userId, String projectId) async {
    try {
      final tasksOfProject = await _tasks(
        userId,
      ).where('projectId', isEqualTo: projectId).get();

      final batch = _db.batch();
      for (final doc in tasksOfProject.docs) {
        batch.update(doc.reference, {'projectId': null});
      }
      batch.delete(_projects(userId).doc(projectId));
      return await _write(batch.commit());
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // Método auxiliar partilhado por todas as escritas.
  // O Firestore tem persistência offline: a escrita fica logo guardada no
  // dispositivo, mas o Future só termina quando o SERVIDOR confirma.
  // Sem internet ficaria à espera para sempre, por isso usamos um timeout:
  //   - confirmou a tempo   -> true  (gravado no servidor)
  //   - passou o timeout    -> false (gravado só no dispositivo; sincroniza
  //                                   automaticamente quando houver rede)
  // Outros erros (ex.: permission-denied) são convertidos em AppException
  // e sobem até aos ecrãs, que mostram uma mensagem ao utilizador.
  Future<bool> _write(Future<Object?> operation) async {
    try {
      await operation.timeout(_timeout);
      return true;
    } on TimeoutException {
      return false;
    } on FirebaseException catch (e) {
      throw _toAppException(e);
    }
  }

  // Converte um erro do Firestore numa mensagem simples para o utilizador
  AppException _toAppException(Object error) {
    if (error is AppException) return error;
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return AppException(
            'You do not have permission to do this.',
            code: error.code,
          );
        case 'unavailable':
          return AppException(
            'No internet connection. Check your connection and try again.',
            code: error.code,
          );
        case 'not-found':
          return AppException('This task no longer exists.', code: error.code);
        default:
          return AppException(
            error.message ?? 'Something went wrong. Please try again.',
            code: error.code,
          );
      }
    }
    return AppException('Something went wrong. Please try again.');
  }
}
