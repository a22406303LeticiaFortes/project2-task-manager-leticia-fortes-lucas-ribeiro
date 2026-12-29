// ============================================================================
// providers/data_provider.dart — GESTÃO DE ESTADO DAS TAREFAS
// (DataProvider é o nome pedido no enunciado; no Project 1 era TaskProvider)
// Guarda o estado partilhado pelos ecrãs (filtros + stream de tarefas) e faz
// a ponte entre a UI e o DataRepository.
// Fluxo: UI -> DataProvider -> DataRepository -> FirestoreService -> Firestore
// Sabe qual é o utilizador com login (setUser, chamado no main.dart) e só
// mostra as tarefas DESSE utilizador.
// ============================================================================

import 'dart:async'; // Para StreamSubscription

import 'package:flutter/foundation.dart'; // Contém ChangeNotifier
import 'package:image_picker/image_picker.dart' show ImageSource;

import '../models/project_model.dart';
import '../models/task_model.dart';
import '../repositories/data_repository.dart';
import '../services/notification_service.dart';
import '../services/native_service.dart';
import '../services/storage_service.dart';
import '../utils/constants.dart';

// ChangeNotifier permite avisar os widgets (notifyListeners) quando o estado
// muda; os widgets que usam context.watch reconstroem-se automaticamente.
class DataProvider extends ChangeNotifier {
  // Instância do serviço que fala com o Firestore ("_" = privado ao ficheiro)
  final DataRepository _repository = DataRepository();
  final NotificationService _notifications = NotificationService.instance;
  final StorageService _storage = StorageService();
  final NativeService _native = NativeService();

  // Opções do filtro de estado mostradas como ChoiceChips na lista
  static const List<String> filters = ['All', 'Pending', 'Completed'];

  // Valor especial do filtro de categoria: 'All' ou uma de Task.categories
  static const String allCategories = 'All';

  // ---------- Estado privado ----------
  String? _userId; // UID do utilizador com login (null = ninguém)
  String _filter = 'All';
  String _category = allCategories;
  String? _projectId; // Filtro por projeto (null = todos os projetos)
  int _limit = AppConstants.pageSize; // Paginação: tarefas carregadas
  double? _uploadProgress; // Progresso do upload de um anexo (null = nenhum)
  Stream<List<Task>> _tasksStream = const Stream.empty();

  // Lista de projetos do utilizador, sempre atualizada (tempo real)
  List<Project> _projects = [];
  StreamSubscription<List<Project>>? _projectsSubscription;

  // ---------- Getters públicos (só leitura) ----------
  // A UI lê o estado mas só o altera através dos métodos abaixo
  // (encapsulamento).
  String get filter => _filter;
  String get category => _category;
  String? get projectId => _projectId;
  int get limit => _limit;
  double? get uploadProgress => _uploadProgress;
  List<Project> get projects => _projects;
  Stream<List<Task>> get tasksStream => _tasksStream;

  // Procura um projeto pelo id (null se não existir)
  Project? projectById(String? id) {
    for (final project in _projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  // Chamado pelo main.dart (ChangeNotifierProxyProvider) sempre que o
  // AuthProvider muda. Se mudou de utilizador, começa uma stream nova
  // com as tarefas dele e repõe os filtros.
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _filter = 'All';
    _category = allCategories;
    _projectId = null;
    _limit = AppConstants.pageSize;
    _tasksStream = _buildStream();
    _listenToProjects();
    // Avisa a UI só DEPOIS do build atual (este método corre dentro do
    // update do ProxyProvider, onde não se pode chamar notifyListeners)
    Future.microtask(notifyListeners);
  }

  // Começa a ouvir os projetos do utilizador atual (e pára os do anterior)
  void _listenToProjects() {
    _projectsSubscription?.cancel();
    _projects = [];
    final userId = _userId;
    if (userId == null) return;
    _projectsSubscription = _repository.getProjects(userId).listen(
          (projects) {
        _projects = projects;
        notifyListeners();
      },
      onError: (_) {}, // Sem projetos se houver erro (ex.: offline)
    );
  }

  // Cria a query no Firestore conforme o filtro de ESTADO
  Stream<List<Task>> _buildStream() {
    final userId = _userId;
    if (userId == null) return const Stream.empty();
    if (_filter == 'Pending') {
      return _repository.getTasks(userId, isCompleted: false, limit: _limit);
    }
    if (_filter == 'Completed') {
      return _repository.getTasks(userId, isCompleted: true, limit: _limit);
    }
    return _repository.getTasks(userId, limit: _limit);
  }

  // Muda o filtro de ESTADO e cria uma NOVA query no Firestore.
  // Este filtro é feito NO SERVIDOR (where completed == ...), por isso
  // só são descarregadas as tarefas necessárias.
  void setFilter(String newFilter) {
    _filter = newFilter;
    _limit = AppConstants.pageSize; // Novo filtro -> volta à 1.ª página
    _tasksStream = _buildStream();
    notifyListeners(); // Avisa a UI -> StreamBuilder passa a ouvir a nova stream
  }

  // Muda o filtro de CATEGORIA.
  // Aqui não mudamos a query: o filtro é aplicado LOCALMENTE.
  void setCategory(String newCategory) {
    _category = newCategory;
    notifyListeners();
  }

  // PAGINAÇÃO: carrega mais uma página de tarefas.
  // A query passa a ter um limit maior e a stream é recriada.
  void loadMore() {
    _limit += AppConstants.pageSize;
    _tasksStream = _buildStream();
    notifyListeners();
  }

  // PULL-TO-REFRESH: volta à 1.ª página e recria a query no Firestore
  void refresh() {
    _limit = AppConstants.pageSize;
    _tasksStream = _buildStream();
    notifyListeners();
  }

  // PESQUISA pelo início do título (query no Firestore)
  Future<List<Task>> searchItems(String query) =>
      _repository.searchItems(_userId!, query);

  // Muda o filtro de PROJETO (também aplicado localmente)
  void setProject(String? projectId) {
    _projectId = projectId;
    notifyListeners();
  }

  // Aplica os filtros locais: categoria e projeto
  List<Task> filterTasks(List<Task> tasks) {
    final byCategory = filterByCategory(tasks);
    if (_projectId == null) return byCategory;
    return byCategory.where((task) => task.projectId == _projectId).toList();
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
  // Depois de gravar, agenda/atualiza/cancela o LEMBRETE da tarefa
  // (notificação local no dispositivo).
  Future<bool> addTask(Task task) async {
    final synced = await _repository.addTask(_userId!, task);
    await _updateReminder(task);
    return synced;
  }

  Future<bool> updateTask(Task task) async {
    final synced = await _repository.updateTask(_userId!, task);
    await _updateReminder(task);
    return synced;
  }

  // Apagar uma tarefa apaga também os anexos dela no Storage
  // (o enunciado pede para apagar os ficheiros quando os dados são apagados)
  Future<bool> deleteTask(Task task) async {
    try {
      await _storage.deleteFolder(StorageService.taskFolder(_userId!, task.id));
    } catch (_) {
      // Sem internet: a tarefa é apagada na mesma
    }
    final synced = await _repository.deleteTask(_userId!, task.id);
    await _cancelReminder(task);
    return synced;
  }

  Future<bool> toggleComplete(Task task) async {
    final synced = await _repository.toggleComplete(_userId!, task);
    // Concluída -> cancela o lembrete; reaberta -> volta a agendar
    await _updateReminder(task.copyWith(isCompleted: !task.isCompleted));
    return synced;
  }

  // REAGENDAR por causa do tempo: muda a data limite de uma tarefa ao ar
  // livre para um dia com bom tempo (e guarda a nova previsão)
  Future<bool> rescheduleTask(
    Task task,
    DateTime newDate,
    Map<String, dynamic>? weather,
  ) {
    return updateTask(task.copyWith(dueDate: newDate, weather: weather));
  }

  // Os lembretes nunca impedem de gravar a tarefa (ex.: sem permissão)
  Future<void> _updateReminder(Task task) async {
    try {
      await _notifications.scheduleTaskReminder(task);
    } catch (_) {}
  }

  Future<void> _cancelReminder(Task task) async {
    try {
      await _notifications.cancelTaskReminder(task);
    } catch (_) {}
  }

  // ---------- Anexos ----------
  // 1. câmara/galeria (comprimida)  2. upload com progresso
  // 3. acrescenta o URL ao array attachments da tarefa
  // Devolve a tarefa atualizada (ou null se o utilizador cancelar).
  Future<Task?> addAttachment(Task task, ImageSource source) async {
    final file = await _native.pickImage(source);
    if (file == null) return null;

    _uploadProgress = 0;
    notifyListeners();
    try {
      final url = await _storage.uploadImage(
        StorageService.newAttachmentPath(_userId!, task.id),
        file,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );
      if (url == null) return null;
      await _repository.addAttachment(_userId!, task.id, url);
      return task.copyWith(attachments: [...task.attachments, url]);
    } finally {
      _uploadProgress = null;
      notifyListeners();
    }
  }

  // Remove o anexo da tarefa E apaga o ficheiro do Storage (não fica órfão)
  Future<Task> removeAttachment(Task task, String url) async {
    await _repository.removeAttachment(_userId!, task.id, url);
    await _storage.deleteImageByUrl(url);
    return task.copyWith(
      attachments: task.attachments.where((u) => u != url).toList(),
    );
  }

  // Marca/desmarca uma subtarefa (transação no FirestoreService).
  // Devolve a tarefa atualizada para o ecrã de detalhe.
  Future<Task> toggleSubtask(Task task, String subtaskId) =>
      _repository.toggleSubtask(_userId!, task.id, subtaskId);

  // ---------- Projetos ----------
  Future<bool> addProject(Project project) =>
      _repository.addProject(_userId!, project);

  Future<bool> deleteProject(String projectId) {
    // Se o filtro estava neste projeto, volta a mostrar todos
    if (_projectId == projectId) setProject(null);
    return _repository.deleteProject(_userId!, projectId);
  }

  @override
  void dispose() {
    _projectsSubscription?.cancel();
    super.dispose();
  }
}
