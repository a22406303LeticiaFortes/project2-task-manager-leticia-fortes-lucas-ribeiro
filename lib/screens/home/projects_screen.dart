// ============================================================================
// screens/home/projects_screen.dart — GERIR PROJETOS
// Lista os projetos do utilizador (users/{userId}/projects) e permite
// criar (nome + cor) e apagar. Ao apagar, as tarefas desse projeto NÃO são
// apagadas: ficam sem projeto (batch write no FirestoreService).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/project_model.dart';
import '../../providers/data_provider.dart';
import '../../utils/app_exception.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/error_widget.dart';

class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  // Abre a caixa para criar um projeto novo
  Future<void> _addProject(BuildContext context) async {
    final project = await showDialog<Project>(
      context: context,
      builder: (context) => const _NewProjectDialog(),
    );
    if (project == null || !context.mounted) return;

    try {
      final synced = await context.read<DataProvider>().addProject(project);
      if (!context.mounted) return;
      if (synced) {
        showSuccessSnackBar(context, 'Project created.');
      } else {
        showOfflineSnackBar(context);
      }
    } on AppException catch (e) {
      if (context.mounted) {
        showErrorDialog(context, 'Failed to create project: ${e.message}');
      }
    }
  }

  Future<void> _deleteProject(BuildContext context, Project project) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete "${project.name}"?',
      message: 'The tasks of this project will be kept, without a project.',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );
    if (!confirmed || !context.mounted) return;

    try {
      final synced = await context.read<DataProvider>().deleteProject(
        project.id,
      );
      if (!context.mounted) return;
      if (synced) {
        showSuccessSnackBar(context, 'Project deleted.');
      } else {
        showOfflineSnackBar(context);
      }
    } on AppException catch (e) {
      if (context.mounted) {
        showErrorDialog(context, 'Failed to delete project: ${e.message}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<DataProvider>().projects;

    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addProject(context),
        tooltip: 'New project',
        child: const Icon(Icons.add),
      ),
      body: projects.isEmpty
          ? const ErrorView(
              icon: Icons.folder_open,
              message: 'No projects yet.\nTap + to create your first project!',
            )
          : ListView.builder(
              itemCount: projects.length,
              itemBuilder: (context, index) {
                final project = projects[index];
                return ListTile(
                  // Bolinha com a cor do projeto
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: project.colorValue,
                  ),
                  title: Text(project.name),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete project',
                    onPressed: () => _deleteProject(context, project),
                  ),
                );
              },
            ),
    );
  }
}

// Caixa de diálogo com o nome e a cor do projeto novo.
// É Stateful porque guarda a cor escolhida (estado local -> setState).
class _NewProjectDialog extends StatefulWidget {
  const _NewProjectDialog();

  @override
  State<_NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<_NewProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _color = Project.colors.first;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _create() {
    if (!_formKey.currentState!.validate()) return;
    // Devolve o projeto ao ecrã anterior (que o grava no Firestore)
    Navigator.pop(
      context,
      Project(
        id: '', // O Firestore gera o ID
        name: _nameController.text.trim(),
        color: _color,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New project'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Name'),
              // Regras do Firestore: nome com 1 a 50 caracteres
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a name';
                }
                if (value.trim().length > 50) {
                  return 'Name must have at most 50 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Bolinhas de cor para escolher (a escolhida tem um visto)
            Wrap(
              spacing: 8,
              children: Project.colors.map((hex) {
                return GestureDetector(
                  onTap: () => setState(() => _color = hex),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Project.hexToColor(hex),
                    child: _color == hex
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _create, child: const Text('Create')),
      ],
    );
  }
}
