// ============================================================================
// utils/helpers.dart — FUNÇÕES DE AJUDA
// Pequenas funções usadas em vários ecrãs (formatação de datas e cores).
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint;
import 'package:flutter/material.dart';

// Formata uma data como dd/mm/aaaa.
// padLeft(2, '0') acrescenta zero à esquerda: 5 -> "05".
String formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

// Data + hora no formato dd/mm/aaaa hh:mm (ex.: lembretes)
String formatDateTime(DateTime date) {
  return '${formatDate(date)} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

// Só a hora: hh:mm (ex.: melhor hora para uma tarefa ao ar livre)
String formatTime(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

// A data sem as horas (para comparar dias)
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

// true se as duas datas forem do mesmo dia
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// Cor associada a cada prioridade (vermelho, laranja, verde).
// Centralizado aqui para que lista e detalhe usem sempre as mesmas cores.
Color priorityColor(String priority) {
  switch (priority) {
    case 'High':
      return Colors.red;
    case 'Medium':
      return Colors.orange;
    default: // 'Low'
      return Colors.green;
  }
}

// Mostra um local como "38.7223, -9.1393" (latitude, longitude)
String formatLocation(GeoPoint location) {
  return '${location.latitude.toStringAsFixed(4)}, '
      '${location.longitude.toStringAsFixed(4)}';
}
