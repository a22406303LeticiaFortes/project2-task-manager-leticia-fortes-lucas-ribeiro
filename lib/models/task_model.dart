// ============================================================================
// models/task_model.dart — MODELO DE DADOS
// Representa UMA tarefa e sabe converter-se de/para o formato do Firestore.
// Separar o modelo da UI e do serviço = separação de responsabilidades.
// No Firestore os campos seguem a estrutura do enunciado do Project 2:
// priority em minúsculas (low/medium/high) e completed (boolean).
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart'; // Para o tipo Timestamp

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
  });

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
    );
  }

  // Cria uma CÓPIA da tarefa alterando só alguns campos.
  // Como a Task é imutável, é assim que "mudamos" uma tarefa
  // (ex.: marcar como concluída sem perder os outros campos).
  Task copyWith({bool? isCompleted}) {
    return Task(
      id: id,
      title: title,
      description: description,
      dueDate: dueDate,
      priority: priority,
      category: category,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      projectId: projectId,
    );
  }

  // DART -> FIRESTORE
  // Gera o Map que é gravado no documento.
  // O id NÃO é incluído: é o próprio nome do documento no Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate), // DateTime -> Timestamp
      'priority': priority.toLowerCase(), // 'High' -> 'high'
      'category': category,
      'completed': isCompleted,
      'createdAt': Timestamp.fromDate(createdAt),
      'projectId': projectId, // null se a tarefa não tiver projeto
    };
  }

  // 'high' -> 'High' (primeira letra maiúscula)
  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}
