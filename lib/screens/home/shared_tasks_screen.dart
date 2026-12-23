// ============================================================================
// screens/home/shared_tasks_screen.dart — TAREFAS PARTILHADAS COMIGO
// Mostra, em tempo real, as tarefas que OUTROS utilizadores partilharam
// com o meu email (tarefas colaborativas).
// Posso marcá-las como concluídas/pendentes; só o dono as edita ou apaga.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/data_provider.dart';
import '../../utils/app_exception.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/error_widget.dart';
import '../../widgets/specific/task_card.dart';

class SharedTasksScreen extends StatelessWidget {
  const SharedTasksScreen({super.key});

  // Detalhe simples (só leitura) de uma tarefa partilhada
  void _showDetails(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(task.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(task.description),
            SizedBox(height: 12),
            Text('Due date: ${formatDate(task.dueDate)}'),
            Text('Priority: ${task.priority}'),
            Text('Shared by: ${task.ownerEmail ?? 'Unknown'}'),
            if (task.subtasks.isNotEmpty)
              Text('Subtasks: ${task.doneSubtasks}/${task.subtasks.length}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = context.watch<DataProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Shared with me')),
      body: StreamBuilder<List<Task>>(
        stream: dataProvider.sharedTasksStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              icon: Icons.cloud_off,
              message: 'Could not load shared tasks.\n'
                  'Check your internet connection and try again.',
            );
          }
          final tasks = snapshot.data ?? [];
          if (tasks.isEmpty) {
            return ErrorView(
              icon: Icons.people,
              message: 'No shared tasks yet.\n'
                  'When someone shares a task with you, it appears here.',
            );
          }
          return ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return TaskCard(
                task: task,
                onTap: () => _showDetails(context, task),
                // Quem recebe a tarefa pode concluí-la (colaboração)
                onToggle: () async {
                  try {
                    final synced = await dataProvider.toggleSharedComplete(
                      task,
                    );
                    if (!synced && context.mounted) {
                      showOfflineSnackBar(context);
                    }
                  } on AppException catch (e) {
                    if (context.mounted) {
                      showErrorDialog(
                        context,
                        'Failed to update task: ${e.message}',
                      );
                    }
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
