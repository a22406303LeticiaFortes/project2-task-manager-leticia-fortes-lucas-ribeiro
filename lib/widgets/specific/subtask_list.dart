// ============================================================================
// widgets/specific/subtask_list.dart — LISTA DE SUBTAREFAS COM PROGRESSO
// Mostra a barra de progresso (ex.: 2/3) e uma checkbox por subtarefa.
// Recebe os dados por parâmetro e avisa o ecrã pelo callback onToggle
// (o widget não fala com o Firestore).
// ============================================================================

import 'package:flutter/material.dart';

import '../../models/subtask_model.dart';

class SubtaskList extends StatelessWidget {
  final List<Subtask> subtasks;
  final void Function(Subtask subtask) onToggle;

  const SubtaskList({
    super.key,
    required this.subtasks,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final done = subtasks.where((s) => s.done).length;
    final progress = subtasks.isEmpty ? 0.0 : done / subtasks.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subtasks ($done/${subtasks.length})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        // Barra de progresso: 0.0 (nada feito) a 1.0 (tudo feito)
        LinearProgressIndicator(value: progress, minHeight: 6),
        const SizedBox(height: 4),
        ...subtasks.map(
              (subtask) => CheckboxListTile(
            value: subtask.done,
            onChanged: (_) => onToggle(subtask),
            title: Text(
              subtask.title,
              style: TextStyle(
                decoration: subtask.done ? TextDecoration.lineThrough : null,
              ),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}
