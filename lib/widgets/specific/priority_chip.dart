// ============================================================================
// widgets/specific/priority_chip.dart — ETIQUETA DE PRIORIDADE
// Específico desta app: mostra Low/Medium/High com a cor certa.
// ============================================================================

import 'package:flutter/material.dart';

import '../../utils/helpers.dart';

// Etiqueta colorida com a prioridade da tarefa (usada na lista e no detalhe)
class PriorityChip extends StatelessWidget {
  final String priority;

  const PriorityChip({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = priorityColor(priority);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        // Fundo da mesma cor mas com 15% de opacidade
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        priority,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}