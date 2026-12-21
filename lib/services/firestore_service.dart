// ============================================================================
// services/firestore_service.dart — CAMADA DE ACESSO A DADOS (Firestore)
// É o ÚNICO ficheiro que fala diretamente com o Firestore.
// Se um dia mudássemos de base de dados, só este ficheiro mudava.
// Cada utilizador tem as SUAS tarefas em users/{userId}/tasks, por isso
// todos os métodos recebem o userId (dados isolados por UID).
// ============================================================================

import 'dart:async'; // Para TimeoutException

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Referência à subcoleção de tarefas de UM utilizador:
  // users/{userId}/tasks (cada documento = uma tarefa).
  CollectionReference<Map<String, dynamic>> _tasks(String userId) =>
      _db.collection('users').doc(userId).collection('tasks');

  // Tempo máximo que esperamos pela confirmação do servidor.
  // Se passar, consideramos que o dispositivo está offline.
  static const Duration _timeout = Duration(seconds: 10);

  // ---------- READ (tempo real) ----------
  // Devolve uma STREAM: sempre que o utilizador cria/edita/apaga uma tarefa,
  // a stream emite a nova lista e a UI atualiza-se sozinha.
  // isCompleted == null -> todas | true -> concluídas | false -> pendentes
  Stream<List<Task>> getTasks(String userId, {bool? isCompleted}) {
    Query<Map<String, dynamic>> query;

    if (isCompleted == null) {
      // Todas as tarefas, ordenadas pela data limite no servidor (orderBy).
      // limit(100) protege contra listas enormes (desempenho e custos).
      query = _tasks(userId).orderBy('dueDate').limit(100);
    } else {
      // where + orderBy em campos DIFERENTES exige um índice composto no
      // Firestore. Para evitar isso, filtramos no servidor com where e
      // ordenamos a lista localmente (ver sort abaixo).
      query = _tasks(userId)
          .where('completed', isEqualTo: isCompleted)
          .limit(100);
    }

    // snapshots() = escuta em tempo real.
    // map transforma cada QuerySnapshot numa List<Task>.
    return query.snapshots().map((snapshot) {
      final tasks = snapshot.docs
          .map((doc) => Task.fromFirestore(doc.data(), doc.id))
          .toList();
      // Ordenação local por data limite (garante a mesma ordem em todos
      // os filtros, mesmo quando a query não tem orderBy).
      tasks.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return tasks;
    });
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

  // ---------- Marcar como concluída / pendente ----------
  // Atualiza APENAS o campo completed (mais eficiente que reescrever tudo).
  Future<bool> toggleComplete(String userId, Task task) => _write(
    _tasks(userId).doc(task.id).update({'completed': !task.isCompleted}),
  );

  // Método auxiliar partilhado por todas as escritas.
  // O Firestore tem persistência offline: a escrita fica logo guardada no
  // dispositivo, mas o Future só termina quando o SERVIDOR confirma.
  // Sem internet ficaria à espera para sempre, por isso usamos um timeout:
  //   - confirmou a tempo   -> true  (gravado no servidor)
  //   - passou o timeout    -> false (gravado só no dispositivo; sincroniza
  //                                   automaticamente quando houver rede)
  // Outros erros (ex.: permission-denied) NÃO são apanhados aqui: sobem até
  // aos ecrãs, que mostram uma mensagem ao utilizador.
  Future<bool> _write(Future<Object?> operation) async {
    try {
      await operation.timeout(_timeout);
      return true;
    } on TimeoutException {
      return false;
    }
  }
}
