// ============================================================================
// widgets/specific/task_card.dart — CARTÃO DE UMA TAREFA
// Específico desta app: uma linha da lista de tarefas.
// ============================================================================

import 'package:flutter/material.dart';

import '../../models/task_model.dart';
import '../../utils/helpers.dart';
import 'priority_chip.dart';

// Cartão de UMA tarefa na lista.
// Recebe callbacks (onTap, onToggle) em vez de fazer a lógica ele próprio:
// o widget só desenha, quem o usa decide o que acontece (reutilizável).
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap; // Abrir o detalhe
  final VoidCallback onToggle; // Marcar concluída/pendente

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    // Uma tarefa está em atraso se está pendente e a data limite já passou
    final isOverdue =
        !task.isCompleted && task.dueDate.isBefore(DateTime.now());

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (_) => onToggle(),
        ),
        title: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          ),
        ),
        // Categoria + data; acrescenta "(overdue)" a vermelho se estiver atrasada
        // e, se tiver subtarefas, o progresso (ex.: 1/3)
        subtitle: Text(
          '${task.category} • Due ${formatDate(task.dueDate)}'
              '${isOverdue ? ' (overdue)' : ''}'
              '${task.subtasks.isEmpty ? '' : ' • ${task.doneSubtasks}/${task.subtasks.length}'}',
          style: TextStyle(color: isOverdue ? Colors.red : null),
        ),
        trailing: PriorityChip(priority: task.priority),
        onTap: onTap,
      ),
    );
  }
}