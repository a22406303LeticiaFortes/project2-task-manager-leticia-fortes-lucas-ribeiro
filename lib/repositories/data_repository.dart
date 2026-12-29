// ============================================================================
// repositories/data_repository.dart — CAMADA DE DADOS DAS TAREFAS
// O DataProvider pede as tarefas e os projetos ao repositório, e o
// repositório pede-os ao FirestoreService.
// Assim o DataProvider não sabe de onde vêm os dados: só fala com o
// repositório. Se um dia mudássemos de backend, só os repositórios e os
// services mudavam.
// ============================================================================

import '../models/project_model.dart';
import '../models/task_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

class DataRepository {
  final FirestoreService _firestoreService = FirestoreService();

  // ---------- TAREFAS ----------
  Stream<List<Task>> getTasks(
    String userId, {
    bool? isCompleted,
    int limit = AppConstants.pageSize,
  }) => _firestoreService.getTasks(
    userId,
    isCompleted: isCompleted,
    limit: limit,
  );

  Future<List<Task>> searchItems(String userId, String query) =>
      _firestoreService.searchItems(userId, query);

  Future<bool> addTask(String userId, Task task) =>
      _firestoreService.addTask(userId, task);

  Future<bool> updateTask(String userId, Task task) =>
      _firestoreService.updateTask(userId, task);

  Future<bool> deleteTask(String userId, String taskId) =>
      _firestoreService.deleteTask(userId, taskId);

  Future<bool> toggleComplete(String userId, Task task) =>
      _firestoreService.toggleComplete(userId, task);

  Future<Task> toggleSubtask(String userId, String taskId, String subtaskId) =>
      _firestoreService.toggleSubtask(userId, taskId, subtaskId);

  // ---------- ANEXOS ----------
  Future<bool> addAttachment(String userId, String taskId, String url) =>
      _firestoreService.addAttachment(userId, taskId, url);

  Future<bool> removeAttachment(String userId, String taskId, String url) =>
      _firestoreService.removeAttachment(userId, taskId, url);

  // ---------- PROJETOS ----------
  Stream<List<Project>> getProjects(String userId) =>
      _firestoreService.getProjects(userId);

  Future<bool> addProject(String userId, Project project) =>
      _firestoreService.addProject(userId, project);

  Future<bool> deleteProject(String userId, String projectId) =>
      _firestoreService.deleteProject(userId, projectId);
}
