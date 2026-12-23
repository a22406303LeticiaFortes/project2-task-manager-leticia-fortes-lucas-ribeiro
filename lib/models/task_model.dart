// ============================================================================
// models/task_model.dart — MODELO DE DADOS
// Representa UMA tarefa e sabe converter-se de/para o formato do Firestore.
// Separar o modelo da UI e do serviço = separação de responsabilidades.
// No Firestore os campos seguem a estrutura do enunciado do Project 2:
// priority em minúsculas (low/medium/high) e completed (boolean).
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart'; // Para o tipo Timestamp

import 'subtask_model.dart';

class Task {
  // Todos os campos são "final": a Task é IMUTÁVEL.
  // Para alterar uma tarefa criamos um objeto novo (ver detail_screen).
  // Vantagem: evita alterações acidentais e torna o estado previsível.
  final String id; // ID do documento no Firestore
  final String title;
  final String description;
  final DateTime dueDate;
  final String priority; // 'Low' | 'Medium' | 'High'
  final String category; // 'University' | 'Personal' | 'Work' | 'Other'
  final bool isCompleted;
  final DateTime createdAt;
  final String? projectId; // Projeto a que pertence (null = sem projeto)
  final List<Subtask> subtasks; // Passos da tarefa (array no Firestore)
  final DateTime? reminderAt; // Lembrete (notificação local); null = nenhum
  final List<String> attachments; // URLs das imagens no Firebase Storage
  final bool isOutdoor; // Tarefa ao ar livre -> usa a previsão do tempo
  // Previsão guardada na tarefa (campo "weather: object" do enunciado)
  final Map<String, dynamic>? weather;
  // Local da tarefa (campo "location: geopoint" do enunciado): usado nos
  // lembretes por localização. null = tarefa sem local
  final GeoPoint? location;
  // TAREFAS COLABORATIVAS: dono da tarefa e emails com quem foi partilhada
  final String? ownerId;
  final String? ownerEmail;
  final List<String> sharedWith;

  // Opções fixas usadas nos dropdowns do formulário e nos filtros.
  // "static const" = pertencem à classe (não a cada tarefa) e não mudam.
  // Centralizar aqui evita repetir as listas em vários ecrãs.
  static const List<String> priorities = ['Low', 'Medium', 'High'];
  static const List<String> categories = [
    'University',
    'Personal',
    'Work',
    'Other',
  ];

  // Construtor com parâmetros nomeados.
  // "required" obriga a passar o valor; isCompleted tem valor por defeito.
  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    required this.category,
    this.isCompleted = false,
    required this.createdAt,
    this.projectId,
    this.subtasks = const [],
    this.reminderAt,
    this.attachments = const [],
    this.isOutdoor = false,
    this.weather,
    this.location,
    this.ownerId,
    this.ownerEmail,
    this.sharedWith = const [],
  });

  // A tarefa está partilhada com alguém?
  bool get isShared => sharedWith.isNotEmpty;

  // Progresso das subtarefas, ex.: 2 de 3 feitas
  int get doneSubtasks => subtasks.where((s) => s.done).length;

  // FIRESTORE -> DART
  // "factory" = construtor que pode fazer lógica antes de criar o objeto.
  // Recebe o Map do documento e o seu ID (o ID não vem dentro do Map).
  factory Task.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Task(
      id: documentId,
      // O operador ?? dá um valor por defeito se o campo não existir (null).
      // Assim a app não rebenta com documentos incompletos.
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      // O Firestore guarda datas como Timestamp -> convertemos para DateTime
      dueDate: data['dueDate'] != null
          ? (data['dueDate'] as Timestamp).toDate()
          : DateTime.now(),
      // No Firestore está em minúsculas ('high'); na app mostramos 'High'
      priority: _capitalize(data['priority'] ?? 'medium'),
      category: data['category'] ?? 'Other',
      isCompleted: data['completed'] ?? false,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      projectId: data['projectId'],
      // Cada elemento do array é um Map -> converte para Subtask
      subtasks: (data['subtasks'] as List<dynamic>? ?? [])
          .map((s) => Subtask.fromMap(Map<String, dynamic>.from(s as Map)))
          .toList(),
      reminderAt: data['reminderAt'] != null
          ? (data['reminderAt'] as Timestamp).toDate()
          : null,
      attachments: List<String>.from(data['attachments'] ?? []),
      isOutdoor: data['outdoor'] ?? false,
      weather: data['weather'] != null
          ? Map<String, dynamic>.from(data['weather'] as Map)
          : null,
      // O Firestore devolve o geopoint já como GeoPoint
      location: data['location'] as GeoPoint?,
      ownerId: data['ownerId'],
      ownerEmail: data['ownerEmail'],
      sharedWith: List<String>.from(data['sharedWith'] ?? []),
    );
  }

  // Cria uma CÓPIA da tarefa alterando só alguns campos.
  // Como a Task é imutável, é assim que "mudamos" uma tarefa
  // (ex.: marcar como concluída sem perder os outros campos).
  Task copyWith({
    DateTime? dueDate,
    bool? isCompleted,
    List<Subtask>? subtasks,
    List<String>? attachments,
    Map<String, dynamic>? weather,
    List<String>? sharedWith,
  }) {
    return Task(
      id: id,
      title: title,
      description: description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority,
      category: category,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      projectId: projectId,
      subtasks: subtasks ?? this.subtasks,
      reminderAt: reminderAt,
      attachments: attachments ?? this.attachments,
      isOutdoor: isOutdoor,
      weather: weather ?? this.weather,
      location: location,
      ownerId: ownerId,
      ownerEmail: ownerEmail,
      sharedWith: sharedWith ?? this.sharedWith,
    );
  }

  // DART -> FIRESTORE
  // Gera o Map que é gravado no documento.
  // O id NÃO é incluído: é o próprio nome do documento no Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      // Título em minúsculas: usado na pesquisa (o Firestore distingue
      // maiúsculas de minúsculas, por isso pesquisamos sempre em minúsculas)
      'titleLower': title.toLowerCase(),
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate), // DateTime -> Timestamp
      'priority': priority.toLowerCase(), // 'High' -> 'high'
      'category': category,
      'completed': isCompleted,
      'createdAt': Timestamp.fromDate(createdAt),
      'projectId': projectId, // null se a tarefa não tiver projeto
      'subtasks': subtasks.map((s) => s.toMap()).toList(),
      'reminderAt': reminderAt != null ? Timestamp.fromDate(reminderAt!) : null,
      'attachments': attachments, // Array de URLs do Storage
      'outdoor': isOutdoor,
      'weather': weather, // null se não for ao ar livre
      'location': location, // GeoPoint ou null
      'ownerId': ownerId,
      'ownerEmail': ownerEmail,
      'sharedWith': sharedWith, // Emails com quem a tarefa está partilhada
    };
  }

  // 'high' -> 'High' (primeira letra maiúscula)
  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}
