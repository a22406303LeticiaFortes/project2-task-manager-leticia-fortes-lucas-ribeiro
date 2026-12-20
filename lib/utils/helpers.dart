// ============================================================================
// utils/helpers.dart — FUNÇÕES DE AJUDA
// Pequenas funções usadas em vários ecrãs (formatação de datas e cores).
// ============================================================================

import 'package:flutter/material.dart';

// Formata uma data como dd/mm/aaaa.
// padLeft(2, '0') acrescenta zero à esquerda: 5 -> "05".
String formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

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