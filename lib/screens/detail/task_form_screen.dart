// ============================================================================
// screens/task_form_screen.dart — FORMULÁRIO PARA CRIAR E EDITAR TAREFAS
// O MESMO ecrã serve para os dois casos:
//   - task == null  -> modo CRIAR (formulário vazio)
//   - task != null  -> modo EDITAR (formulário preenchido)
// Evita duplicar código entre dois ecrãs quase iguais.
// ============================================================================

import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/subtask_model.dart';
import '../../models/task_model.dart';
import '../../providers/data_provider.dart';
import '../../providers/weather_provider.dart';
import '../../services/location_service.dart';
import '../../utils/app_exception.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/dialogs.dart';

// Stateful porque o formulário tem estado LOCAL (data, prioridade,
// categoria, a guardar...) que só interessa a este ecrã -> setState.
class TaskFormScreen extends StatefulWidget {
  // null = criar uma nova tarefa, caso contrário editar esta tarefa
  final Task? task;

  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  // Chave do Form: permite validar todos os campos de uma vez
  final _formKey = GlobalKey<FormState>();
  // Controllers leem/escrevem o texto dos TextFormField
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subtaskController = TextEditingController();

  // ---------- Estado local do formulário (gerido com setState) ----------
  DateTime? _dueDate; // "?" = pode ser null (ainda não escolhida)
  DateTime? _reminderAt; // Lembrete opcional (data + hora)
  String _priority = 'Medium';
  String _category = 'University';
  String? _projectId; // null = sem projeto
  List<Subtask> _subtasks = []; // Subtarefas da tarefa
  bool _isOutdoor = false; // Tarefa ao ar livre -> usa a previsão do tempo
  GeoPoint? _location; // Local da tarefa (lembrete por localização)
  bool _isLocating = false; // true enquanto o GPS procura a posição
  bool _isSaving = false; // true enquanto grava -> desativa botões

  // Getter de conveniência para saber em que modo estamos
  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    // Em modo editar, preenche o formulário com os dados da tarefa
    if (_isEditing) {
      final task = widget.task!;
      _titleController.text = task.title;
      _descriptionController.text = task.description;
      _dueDate = task.dueDate;
      _reminderAt = task.reminderAt;
      _priority = task.priority;
      _category = task.category;
      _projectId = task.projectId;
      _subtasks = List.of(task.subtasks); // Cópia para poder alterar
      _isOutdoor = task.isOutdoor;
      _location = task.location;
    }
  }

  @override
  void dispose() {
    // Liberta os controllers quando o ecrã é fechado (evita memory leaks)
    _titleController.dispose();
    _descriptionController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  // Texto debaixo do "Outdoor task": previsão e melhor hora para a data
  String _outdoorHint(BuildContext context) {
    if (_dueDate == null) return 'Uses the weather forecast for the due date';
    final weather = context.watch<WeatherProvider>();
    final day = weather.dayFor(_dueDate!);
    if (day == null) return 'No forecast for this date yet (next 7 days only)';
    final best = weather.bestTimeFor(_dueDate!);
    return '${day.description}, ${day.maxTemp.round()}°C, '
        'rain ${day.precipitationProbability}%'
        '${best != null ? ' • best time ${formatTime(best.time)}' : ''}';
  }

  // Abre o calendário nativo e guarda a data escolhida
  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    // picked é null se o utilizador cancelar
    if (picked != null) {
      setState(() => _dueDate = picked); // Redesenha o botão com a data
    }
  }

  // Escolhe a data e depois a hora do lembrete
  Future<void> _pickReminder() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _reminderAt ?? _dueDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _reminderAt ?? now.add(const Duration(minutes: 2)),
      ),
    );
    if (time == null) return;

    final reminder = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (reminder.isBefore(DateTime.now())) {
      if (mounted) showErrorDialog(context, 'Choose a time in the future.');
      return;
    }
    setState(() => _reminderAt = reminder);
  }

  // Guarda a localização ATUAL como local da tarefa (GPS)
  Future<void> _useCurrentLocation() async {
    setState(() => _isLocating = true);
    try {
      final position = await LocationService().getCurrentPosition();
      if (!mounted) return;
      setState(
        () => _location = GeoPoint(position.latitude, position.longitude),
      );
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, e.message);
    } catch (e) {
      if (mounted) showErrorDialog(context, 'Could not get your location.');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  // Acrescenta uma subtarefa à lista (ainda não grava: só no "Save")
  void _addSubtask() {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) return;
    setState(() {
      _subtasks.add(
        Subtask(
          // id único dentro da tarefa (data/hora em microssegundos)
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
        ),
      );
      _subtaskController.clear();
    });
  }

  // Valida, (confirma) e grava a tarefa
  Future<void> _save() async {
    // 1) Valida os campos de texto (corre os "validator" de cada campo)
    if (!_formKey.currentState!.validate()) return;

    // 2) Valida a data (não é um TextFormField, por isso valida-se à parte)
    if (_dueDate == null) {
      showErrorDialog(context, 'Please choose a due date.');
      return;
    }

    // Lê os providers ANTES dos await (o context pode deixar de ser
    // válido depois de um await)
    final weatherProvider = context.read<WeatherProvider>();
    final dataProvider = context.read<DataProvider>();

    // 3) Ao editar, pede confirmação antes de gravar alterações
    if (_isEditing) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Save changes?',
        message: 'Do you want to save the changes to this task?',
        confirmText: 'Save',
      );
      if (!confirmed) return;
    }

    // 4) Mostra o indicador de progresso e bloqueia botões (evita duplos cliques)
    setState(() => _isSaving = true);

    // 5) Constrói o objeto Task com os dados do formulário.
    //    ?. e ?? : se estamos a criar (task null) usamos valores novos;
    //    se estamos a editar mantemos o id, o estado e a data de criação.
    final task = Task(
      id: widget.task?.id ?? '', // Ao criar, o Firestore gera o ID
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _dueDate!,
      reminderAt: _reminderAt,
      priority: _priority,
      category: _category,
      isCompleted: widget.task?.isCompleted ?? false,
      createdAt: widget.task?.createdAt ?? DateTime.now(),
      projectId: _projectId,
      subtasks: _subtasks,
      // Os anexos são geridos no ecrã de detalhe: ao editar, mantêm-se
      attachments: widget.task?.attachments ?? const [],
      // Ao ar livre: guarda a previsão para a data limite (API do tempo)
      isOutdoor: _isOutdoor,
      weather: _isOutdoor
          ? weatherProvider.snapshotFor(_dueDate!) ??
                widget.task?.weather
          : null,
      location: _location,
      // Partilha: ao editar mantém o dono e os emails da partilha
      ownerId: widget.task?.ownerId,
      ownerEmail: widget.task?.ownerEmail,
      sharedWith: widget.task?.sharedWith ?? const [],
    );

    try {
      // synced: true = gravado no servidor | false = gravado só offline
      final bool synced = _isEditing
          ? await dataProvider.updateTask(task)
          : await dataProvider.addTask(task);

      // Tarefa com local -> começa a vigiar a posição (se ainda não estava)
      if (_location != null) dataProvider.startLocationReminders();

      // Depois de um await o ecrã pode já ter sido fechado.
      // mounted garante que ainda podemos usar o context.
      if (!mounted) return;
      if (synced) {
        showSuccessSnackBar(
          context,
          _isEditing
              ? 'Task updated successfully!'
              : 'Task added successfully!',
        );
      } else {
        showOfflineSnackBar(context);
      }
      // Fecha o ecrã e DEVOLVE a tarefa ao ecrã anterior
      // (o DetailScreen usa-a para se atualizar).
      Navigator.pop(context, task);
    } on AppException catch (e) {
      // Erros do Firestore já convertidos pelo FirestoreService
      // (ex.: permission-denied, documento não existe)
      if (!mounted) return;
      showErrorDialog(context, 'Failed to save task: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      showErrorDialog(context, 'An unexpected error occurred');
    } finally {
      // finally corre SEMPRE (sucesso ou erro): volta a ativar os botões
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Task' : 'New Task')),
      // Scroll para o teclado não tapar os campos
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------- Título ----------
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                // Validação: obrigatório e com pelo menos 3 caracteres.
                // Devolver uma String = erro; devolver null = válido.
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  if (value.trim().length < 3) {
                    return 'Title must have at least 3 characters';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // ---------- Descrição ----------
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // ---------- Data limite ----------
              // Botão que abre o calendário; mostra a data escolhida
              OutlinedButton.icon(
                onPressed: _pickDueDate,
                icon: Icon(Icons.calendar_today),
                label: Text(
                  _dueDate == null
                      ? 'Choose due date'
                      : 'Due date: ${formatDate(_dueDate!)}',
                ),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              SizedBox(height: 16),

              // ---------- Lembrete (notificação local, opcional) ----------
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickReminder,
                      icon: Icon(Icons.notifications_active),
                      label: Text(
                        _reminderAt == null
                            ? 'Add reminder'
                            : 'Reminder: ${formatDateTime(_reminderAt!)}',
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  // Botão para tirar o lembrete
                  if (_reminderAt != null)
                    IconButton(
                      icon: Icon(Icons.close),
                      tooltip: 'Remove reminder',
                      onPressed: () => setState(() => _reminderAt = null),
                    ),
                ],
              ),
              SizedBox(height: 16),

              // ---------- Local (lembrete por localização, opcional) ----------
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLocating ? null : _useCurrentLocation,
                      icon: _isLocating
                          ? SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.location_on),
                      label: Text(
                        _location == null
                            ? 'Add current location'
                            : 'Location: ${formatLocation(_location!)}',
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  // Botão para tirar o local
                  if (_location != null)
                    IconButton(
                      icon: Icon(Icons.close),
                      tooltip: 'Remove location',
                      onPressed: () => setState(() => _location = null),
                    ),
                ],
              ),
              SizedBox(height: 16),

              // ---------- Tarefa ao ar livre (usa a API do tempo) ----------
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.park),
                title: Text('Outdoor task'),
                subtitle: Text(_outdoorHint(context)),
                value: _isOutdoor,
                onChanged: (value) => setState(() => _isOutdoor = value),
              ),
              SizedBox(height: 16),

              // ---------- Prioridade ----------
              DropdownButtonFormField<String>(
                initialValue: _priority,
                decoration: InputDecoration(
                  labelText: 'Priority',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag),
                ),
                // Opções vêm do modelo (Task.priorities)
                items: Task.priorities
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (value) => setState(() => _priority = value!),
              ),
              SizedBox(height: 16),

              // ---------- Categoria ----------
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.folder),
                ),
                items: Task.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) => setState(() => _category = value!),
              ),
              SizedBox(height: 16),

              // ---------- Projeto (opcional) ----------
              Builder(
                builder: (context) {
                  final projects = context.watch<DataProvider>().projects;
                  // Se o projeto da tarefa foi apagado, mostra "No project"
                  final exists = projects.any((p) => p.id == _projectId);
                  return DropdownButtonFormField<String?>(
                    initialValue: exists ? _projectId : null,
                    decoration: InputDecoration(
                      labelText: 'Project',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.folder_copy),
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text('No project'),
                      ),
                      ...projects.map(
                            (p) => DropdownMenuItem<String?>(
                          value: p.id,
                          child: Text(p.name),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _projectId = value),
                  );
                },
              ),
              SizedBox(height: 16),

              // ---------- Subtarefas ----------
              Text('Subtasks', style: TextStyle(fontWeight: FontWeight.bold)),
              // Lista das subtarefas já adicionadas (com botão para remover)
              ..._subtasks.map(
                    (subtask) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    subtask.done
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                  ),
                  title: Text(subtask.title),
                  trailing: IconButton(
                    icon: Icon(Icons.close),
                    tooltip: 'Remove subtask',
                    onPressed: () => setState(() => _subtasks.remove(subtask)),
                  ),
                ),
              ),
              // Campo para escrever uma subtarefa nova + botão adicionar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _subtaskController,
                      decoration: InputDecoration(hintText: 'New subtask'),
                      onSubmitted: (_) => _addSubtask(),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.add),
                    tooltip: 'Add subtask',
                    onPressed: _addSubtask,
                  ),
                ],
              ),
              SizedBox(height: 24),

              // ---------- Guardar / Cancelar ----------
              ElevatedButton(
                // onPressed null = botão desativado enquanto grava
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
                // Mostra um spinner em vez do texto enquanto grava
                child: _isSaving
                    ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(_isEditing ? 'Save Changes' : 'Add Task'),
              ),
              SizedBox(height: 8),
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
