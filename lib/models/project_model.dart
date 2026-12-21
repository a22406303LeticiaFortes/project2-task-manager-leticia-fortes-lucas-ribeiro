// ============================================================================
// models/project_model.dart — PROJETO (grupo de tarefas)
// Representa um documento em users/{userId}/projects/{projectId}, com os
// campos pedidos no enunciado (Task Manager): name e color.
// Cada tarefa pode pertencer a um projeto (campo projectId da Task).
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart'; // Para o tipo Timestamp
import 'package:flutter/material.dart'; // Para o tipo Color

class Project {
  final String id; // ID do documento no Firestore
  final String name;
  final String color; // Cor em hexadecimal, ex.: '#3F51B5'
  final DateTime createdAt;

  // Cores que o utilizador pode escolher ao criar um projeto
  static const List<String> colors = [
    '#3F51B5', // índigo
    '#E91E63', // rosa
    '#4CAF50', // verde
    '#FF9800', // laranja
    '#009688', // verde-azulado
    '#9C27B0', // roxo
  ];

  Project({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
  });

  // Converte '#3F51B5' no tipo Color do Flutter (para pintar na UI)
  Color get colorValue => hexToColor(color);

  static Color hexToColor(String hex) =>
      Color(int.parse(hex.replaceFirst('#', '0xFF')));

  // FIRESTORE -> DART
  factory Project.fromFirestore(Map<String, dynamic> data, String id) {
    return Project(
      id: id,
      name: data['name'] ?? '',
      color: data['color'] ?? colors.first,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  // DART -> FIRESTORE (o id não vai no Map: é o nome do documento)
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'color': color,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
