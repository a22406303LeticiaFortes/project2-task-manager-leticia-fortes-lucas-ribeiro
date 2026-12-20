// ============================================================================
// providers/task_provider.dart — GESTÃO DE ESTADO (Provider / ChangeNotifier)
// Guarda o estado partilhado pelos ecrãs (filtros + stream de tarefas) e faz
// a ponte entre a UI e o FirestoreService.
// Fluxo: UI -> TaskProvider -> FirestoreService -> Firestore
// ============================================================================

import 'package:flutter/foundation.dart'; // Contém ChangeNotifier

import '../models/task_model.dart';
import '../services/firestore_service.dart';

// ChangeNotifier permite avisar os widgets (notifyListeners) quando o estado
// muda; os widgets que usam context.watch reconstroem-se automaticamente.
class TaskProvider extends ChangeNotifier {
  // Instância do serviço que fala com o Firestore ("_" = privado ao ficheiro)
  final FirestoreService _service = FirestoreService();

  // Opções do filtro de estado mostradas como ChoiceChips na lista
  static const List<String> filters = ['All', 'Pending', 'Completed'];

  // Valor especial do filtro de categoria: 'All' ou uma de Task.categories
  static const String allCategories = 'All';

  // ---------- Estado privado ----------
  String _filter = 'All';
  String _category = allCategories;
  // "late" = é inicializado no construtor, não na declaração
  late Stream<List<Task>> _tasksStream;

  // Ao criar o provider começamos com TODAS as tarefas
  TaskProvider() {
    _tasksStream = _service.getTasks();
  }

  // ---------- Getters públicos (só leitura) ----------
  // A UI lê o estado mas só o altera através dos métodos abaixo
  // (encapsulamento).
  String get filter => _filter;
  String get category => _category;
  Stream<List<Task>> get tasksStream => _tasksStream;

  // Muda o filtro de ESTADO e cria uma NOVA query no Firestore.
  // Este filtro é feito NO SERVIDOR (where isCompleted == ...), por isso
  // só são descarregadas as tarefas necessárias.
  void setFilter(String newFilter) {
    _filter = newFilter;
    if (newFilter == 'Pending') {
      _tasksStream = _service.getTasks(isCompleted: false);
    } else if (newFilter == 'Completed') {
      _tasksStream = _service.getTasks(isCompleted: true);
    } else {
      _tasksStream = _service.getTasks();
    }
    notifyListeners(); // Avisa a UI -> StreamBuilder passa a ouvir a nova stream
  }

  // Muda o filtro de CATEGORIA.
  // Aqui não mudamos a query: o filtro é aplicado LOCALMENTE.
  void setCategory(String newCategory) {
    _category = newCategory;
    notifyListeners();
  }

  // Filtro de categoria feito no CLIENTE (na lista que já veio do Firestore).
  // Porquê? Combinar dois where (isCompleted + category) com orderBy
  // exigiria índices compostos no Firestore. Filtrar localmente é simples e,
  // com no máximo 100 tarefas, não tem impacto no desempenho.
  List<Task> filterByCategory(List<Task> tasks) {
    if (_category == allCategories) return tasks;
    return tasks.where((task) => task.category == _category).toList();
  }

  // ---------- Operações CRUD ----------
  // Apenas delegam no serviço (o provider não sabe COMO se grava).
  // Devolvem true se o servidor confirmou, false se ficou guardado offline.
  // Os erros (FirebaseException) sobem até aos ecrãs, que mostram o diálogo.
  // Não é preciso notifyListeners: a stream do Firestore atualiza sozinha.
  Future<bool> addTask(Task task) => _service.addTask(task);
  Future<bool> updateTask(Task task) => _service.updateTask(task);
  Future<bool> deleteTask(String taskId) => _service.deleteTask(taskId);
  Future<bool> toggleComplete(Task task) => _service.toggleComplete(task);
}
