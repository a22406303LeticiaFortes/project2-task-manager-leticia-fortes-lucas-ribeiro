// ============================================================================
// providers/data_provider.dart — GESTÃO DE ESTADO DAS TAREFAS
// (DataProvider é o nome pedido no enunciado; no Project 1 era TaskProvider)
// Guarda o estado partilhado pelos ecrãs (filtros + stream de tarefas) e faz
// a ponte entre a UI e o FirestoreService.
// Fluxo: UI -> DataProvider -> FirestoreService -> Firestore
// Sabe qual é o utilizador com login (setUser, chamado no main.dart) e só
// mostra as tarefas DESSE utilizador.
// ============================================================================

import 'package:flutter/foundation.dart'; // Contém ChangeNotifier

import '../models/task_model.dart';
import '../services/firestore_service.dart';

// ChangeNotifier permite avisar os widgets (notifyListeners) quando o estado
// muda; os widgets que usam context.watch reconstroem-se automaticamente.
class DataProvider extends ChangeNotifier {
  // Instância do serviço que fala com o Firestore ("_" = privado ao ficheiro)
  final FirestoreService _service = FirestoreService();

  // Opções do filtro de estado mostradas como ChoiceChips na lista
  static const List<String> filters = ['All', 'Pending', 'Completed'];

  // Valor especial do filtro de categoria: 'All' ou uma de Task.categories
  static const String allCategories = 'All';

  // ---------- Estado privado ----------
  String? _userId; // UID do utilizador com login (null = ninguém)
  String _filter = 'All';
  String _category = allCategories;
  Stream<List<Task>> _tasksStream = const Stream.empty();

  // ---------- Getters públicos (só leitura) ----------
  // A UI lê o estado mas só o altera através dos métodos abaixo
  // (encapsulamento).
  String get filter => _filter;
  String get category => _category;
  Stream<List<Task>> get tasksStream => _tasksStream;

  // Chamado pelo main.dart (ChangeNotifierProxyProvider) sempre que o
  // AuthProvider muda. Se mudou de utilizador, começa uma stream nova
  // com as tarefas dele e repõe os filtros.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _filter = 'All';
    _category = allCategories;
    _tasksStream = _buildStream();
    // Avisa a UI só DEPOIS do build atual (este método corre dentro do
    // update do ProxyProvider, onde não se pode chamar notifyListeners)
    Future.microtask(notifyListeners);
  }

  // Cria a query no Firestore conforme o filtro de ESTADO
  Stream<List<Task>> _buildStream() {
    final userId = _userId;
    if (userId == null) return const Stream.empty();
    if (_filter == 'Pending') {
      return _service.getTasks(userId, isCompleted: false);
    }
    if (_filter == 'Completed') {
      return _service.getTasks(userId, isCompleted: true);
    }
    return _service.getTasks(userId);
  }

  // Muda o filtro de ESTADO e cria uma NOVA query no Firestore.
  // Este filtro é feito NO SERVIDOR (where completed == ...), por isso
  // só são descarregadas as tarefas necessárias.
  void setFilter(String newFilter) {
    _filter = newFilter;
    _tasksStream = _buildStream();
    notifyListeners(); // Avisa a UI -> StreamBuilder passa a ouvir a nova stream
  }

  // Muda o filtro de CATEGORIA.
  // Aqui não mudamos a query: o filtro é aplicado LOCALMENTE.
  void setCategory(String newCategory) {
    _category = newCategory;
    notifyListeners();
  }

  // Filtro de categoria feito no CLIENTE (na lista que já veio do Firestore).
  // Porquê? Combinar dois where (completed + category) com orderBy
  // exigiria índices compostos no Firestore. Filtrar localmente é simples e,
  // com no máximo 100 tarefas, não tem impacto no desempenho.
  List<Task> filterByCategory(List<Task> tasks) {
    if (_category == allCategories) return tasks;
    return tasks.where((task) => task.category == _category).toList();
  }

  // ---------- Operações CRUD ----------
  // Apenas delegam no serviço, com o UID do utilizador atual.
  // Devolvem true se o servidor confirmou, false se ficou guardado offline.
  // Os erros sobem até aos ecrãs, que mostram o diálogo.
  // Não é preciso notifyListeners: a stream do Firestore atualiza sozinha.
  Future<bool> addTask(Task task) => _service.addTask(_userId!, task);
  Future<bool> updateTask(Task task) => _service.updateTask(_userId!, task);
  Future<bool> deleteTask(String taskId) =>
      _service.deleteTask(_userId!, taskId);
  Future<bool> toggleComplete(Task task) =>
      _service.toggleComplete(_userId!, task);
}
