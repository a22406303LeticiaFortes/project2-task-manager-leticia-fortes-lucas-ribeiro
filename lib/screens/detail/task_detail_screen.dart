// ============================================================================
// screens/task_detail_screen.dart — DETALHE DE UMA TAREFA
// Mostra todos os campos e permite: editar, apagar e marcar como
// concluída/pendente.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:provider/provider.dart';

import '../../models/subtask_model.dart';
import '../../models/task_model.dart';
import '../../providers/data_provider.dart';
import '../../providers/weather_provider.dart';
import '../../utils/app_exception.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/specific/attachment_grid.dart';
import '../../widgets/specific/priority_chip.dart';
import '../../widgets/specific/subtask_list.dart';
import '../../widgets/specific/task_weather_panel.dart';
import 'task_form_screen.dart';

// Stateful porque o ecrã tem de se atualizar depois de editar ou de
// mudar o estado da tarefa.
class TaskDetailScreen extends StatefulWidget {
  final Task task;

  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  // Cópia LOCAL da tarefa. widget.task é final (não pode mudar), por isso
  // guardamos uma cópia em _task que podemos substituir com setState.
  late Task _task;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
  }

  // ---------- Editar ----------
  Future<void> _edit() async {
    // Abre o formulário em modo editar e ESPERA pelo resultado.
    // O AddEditScreen faz Navigator.pop(context, task) ao gravar.
    final updatedTask = await Navigator.push<Task>(
      context,
      MaterialPageRoute(builder: (context) => TaskFormScreen(task: _task)),
    );
    // Se gravou (não cancelou), atualiza o ecrã com os novos dados
    if (updatedTask != null) {
      setState(() => _task = updatedTask);
    }
  }

  // ---------- Apagar ----------
  Future<void> _delete() async {
    // Ação irreversível -> pede SEMPRE confirmação (botão vermelho)
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: 'This action cannot be undone.',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );
    if (!confirmed || !mounted) return;

    try {
      final synced = await context.read<DataProvider>().deleteTask(_task);
      if (!mounted) return; // O ecrã pode ter fechado durante o await
      if (synced) {
        showSuccessSnackBar(context, 'Task deleted.');
      } else {
        showOfflineSnackBar(context); // Apagada só no dispositivo, por agora
      }
      // Volta à lista (a tarefa já não existe, não faz sentido ficar aqui)
      Navigator.pop(context);
    } on AppException catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'Failed to delete task: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'An unexpected error occurred');
    }
  }

  // ---------- Anexos ----------
  Future<void> _addAttachment() async {
    // Pergunta: câmara ou galeria?
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.photo_camera),
              title: Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library),
              title: Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final updated = await context.read<DataProvider>().addAttachment(
        _task,
        source,
      );
      if (updated == null || !mounted) return;
      setState(() => _task = updated);
      showSuccessSnackBar(context, 'Attachment added.');
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    }
  }

  Future<void> _removeAttachment(String url) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove attachment?',
      message: 'The image will be deleted.',
      confirmText: 'Remove',
      confirmColor: Colors.red,
    );
    if (!confirmed || !mounted) return;

    try {
      final updated = await context.read<DataProvider>().removeAttachment(
        _task,
        url,
      );
      if (mounted) setState(() => _task = updated);
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    }
  }

  // ---------- Partilhar (tarefas colaborativas) ----------
  // Pede o email da conta de outro utilizador e partilha a tarefa
  Future<void> _share() async {
    final email = await showDialog<String>(
      context: context,
      builder: (context) => const _ShareDialog(),
    );
    if (email == null || !mounted) return;

    try {
      final dataProvider = context.read<DataProvider>();
      final synced = await dataProvider.shareTask(_task, email);
      if (!mounted) return;
      final target = email.trim().toLowerCase();
      setState(
        () => _task = _task.copyWith(sharedWith: [..._task.sharedWith, target]),
      );
      if (synced) {
        showSuccessSnackBar(context, 'Task shared with $target.');
      } else {
        showOfflineSnackBar(context);
      }
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    }
  }

  Future<void> _unshare(String email) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Stop sharing?',
      message: '$email will no longer see this task.',
      confirmText: 'Stop sharing',
      confirmColor: Colors.red,
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<DataProvider>().unshareTask(_task, email);
      if (!mounted) return;
      setState(
        () => _task = _task.copyWith(
          sharedWith: _task.sharedWith.where((e) => e != email).toList(),
        ),
      );
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    }
  }

  // ---------- Reagendar por causa do tempo ----------
  Future<void> _reschedule(DateTime newDate) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reschedule task?',
      message: 'Move this task to ${formatDate(newDate)}, a day with better weather?',
      confirmText: 'Reschedule',
    );
    if (!confirmed || !mounted) return;

    try {
      // Nova previsão para o novo dia (fica guardada na tarefa)
      final weather = context.read<WeatherProvider>().snapshotFor(newDate);
      final synced = await context.read<DataProvider>().rescheduleTask(
        _task,
        newDate,
        weather,
      );
      if (!mounted) return;
      setState(
        () => _task = _task.copyWith(dueDate: newDate, weather: weather),
      );
      if (synced) {
        showSuccessSnackBar(context, 'Task moved to ${formatDate(newDate)}.');
      } else {
        showOfflineSnackBar(context);
      }
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    }
  }

  // ---------- Subtarefa feita / por fazer ----------
  Future<void> _toggleSubtask(Subtask subtask) async {
    try {
      final updated = await context.read<DataProvider>().toggleSubtask(
        _task,
        subtask.id,
      );
      if (!mounted) return;
      setState(() => _task = updated); // Atualiza a barra de progresso
    } on AppException catch (e) {
      if (!mounted) return;
      showErrorDialog(context, e.message);
    } catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'An unexpected error occurred');
    }
  }

  // ---------- Concluída / Pendente ----------
  Future<void> _toggleComplete() async {
    try {
      await context.read<DataProvider>().toggleComplete(_task);
      // Como a Task é IMUTÁVEL, criamos uma cópia com isCompleted
      // invertido (copyWith mantém os outros campos, incluindo o projeto).
      // (A lista atualiza-se sozinha através da stream do Firestore.)
      setState(() => _task = _task.copyWith(isCompleted: !_task.isCompleted));
    } on AppException catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'Failed to update task: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'An unexpected error occurred');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Task Details'),
        actions: [
          IconButton(
            icon: Icon(Icons.person_add),
            tooltip: 'Share',
            onPressed: _share,
          ),
          IconButton(icon: Icon(Icons.edit), onPressed: _edit),
          IconButton(icon: Icon(Icons.delete), onPressed: _delete),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- Título + estado + prioridade ----------
            Text(
              _task.title,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  _task.isCompleted ? Icons.check_circle : Icons.pending,
                  color: _task.isCompleted ? Colors.green : Colors.orange,
                ),
                SizedBox(width: 6),
                Text(_task.isCompleted ? 'Completed' : 'Pending'),
                SizedBox(width: 12),
                PriorityChip(priority: _task.priority),
              ],
            ),
            Divider(height: 32),

            // ---------- Descrição ----------
            Text(
              'Description',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              _task.description,
              style: TextStyle(fontSize: 16, height: 1.4),
            ),
            Divider(height: 32),

            // ---------- Outras informações ----------
            // Usa o método auxiliar _buildInfoRow para não repetir layout
            _buildInfoRow(
              Icons.calendar_today,
              'Due date',
              formatDate(_task.dueDate),
            ),
            // Lembrete (só se a tarefa tiver um)
            if (_task.reminderAt != null)
              _buildInfoRow(
                Icons.notifications_active,
                'Reminder',
                formatDateTime(_task.reminderAt!),
              ),
            // Local (só se a tarefa tiver um)
            if (_task.location != null)
              _buildInfoRow(
                Icons.location_on,
                'Location',
                formatLocation(_task.location!),
              ),
            _buildInfoRow(Icons.folder, 'Category', _task.category),
            _buildInfoRow(
              Icons.folder_copy,
              'Project',
              context.watch<DataProvider>().projectById(_task.projectId)?.name ??
                  'No project',
            ),
            _buildInfoRow(
              Icons.access_time,
              'Created',
              formatDate(_task.createdAt),
            ),
            SizedBox(height: 16),

            // ---------- Tempo (só tarefas ao ar livre) ----------
            if (_task.isOutdoor) ...[
              Builder(
                builder: (context) {
                  final weather = context.watch<WeatherProvider>();
                  return TaskWeatherPanel(
                    city: weather.city,
                    dueDate: _task.dueDate,
                    day: weather.dayFor(_task.dueDate),
                    bestTime: weather.bestTimeFor(_task.dueDate),
                    savedWeather: _task.weather,
                    isCompleted: _task.isCompleted,
                    suggestedDate: weather.suggestedDate(_task.dueDate),
                    onReschedule: _reschedule,
                  );
                },
              ),
              SizedBox(height: 16),
            ],

            // ---------- Partilhada com (só se estiver partilhada) ----------
            if (_task.isShared) ...[
              Text(
                'Shared with',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ..._task.sharedWith.map(
                (email) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.person),
                  title: Text(email),
                  trailing: IconButton(
                    icon: Icon(Icons.close),
                    tooltip: 'Stop sharing',
                    onPressed: () => _unshare(email),
                  ),
                ),
              ),
              SizedBox(height: 16),
            ],

            // ---------- Subtarefas (só se existirem) ----------
            // ---------- Anexos (imagens no Firebase Storage) ----------
            AttachmentGrid(
              urls: _task.attachments,
              uploadProgress: context.watch<DataProvider>().uploadProgress,
              onAdd: _addAttachment,
              onRemove: _removeAttachment,
            ),
            SizedBox(height: 16),

            if (_task.subtasks.isNotEmpty) ...[
              SubtaskList(subtasks: _task.subtasks, onToggle: _toggleSubtask),
              SizedBox(height: 16),
            ],

            // ---------- Botão concluir / reabrir ----------
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _toggleComplete,
                icon: Icon(_task.isCompleted ? Icons.undo : Icons.check),
                label: Text(
                  _task.isCompleted ? 'Mark as Pending' : 'Mark as Completed',
                ),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Linha "ícone + etiqueta: valor" reutilizada para data, categoria e criação
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          SizedBox(width: 12),
          Text('$label: ', style: TextStyle(fontWeight: FontWeight.w500)),
          Text(value),
        ],
      ),
    );
  }
}

// Diálogo para escrever o email com quem partilhar a tarefa.
// Stateful porque tem um TextEditingController (libertado no dispose).
class _ShareDialog extends StatefulWidget {
  const _ShareDialog();

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _emailController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Share task'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _emailController,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Email of the other user',
            prefixIcon: Icon(Icons.email),
          ),
          validator: Validators.email,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: Text('Share')),
      ],
    );
  }
}
