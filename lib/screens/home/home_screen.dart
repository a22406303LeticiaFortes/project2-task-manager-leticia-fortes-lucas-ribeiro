// ============================================================================
// screens/home_screen.dart — ECRÃ PRINCIPAL (lista de tarefas)
// Mostra: tempo em Lisboa, filtros (estado + categoria) e a lista de
// tarefas em TEMPO REAL. Botão + para criar tarefa.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Para FirebaseException
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/error_widget.dart';
import '../../widgets/specific/task_card.dart';
import '../../widgets/specific/weather_card.dart';
import '../detail/task_detail_screen.dart';
import '../detail/task_form_screen.dart';
import '../profile/profile_screen.dart';

// Stateless: o ecrã não guarda estado próprio, todo o estado (filtros e
// stream) vive no TaskProvider.
class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // context.watch = lê o provider E fica a ouvir: quando o provider chama
    // notifyListeners() (ex.: mudar filtro), este build volta a correr.
    final taskProvider = context.watch<TaskProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('My Tasks'),
        // Ícone que abre o ecrã de perfil
        actions: [
          IconButton(
            icon: Icon(Icons.account_circle),
            tooltip: 'Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Tempo via API Open-Meteo (funcionalidade bónus)
          WeatherCard(),

          // ---------- Filtro por ESTADO (All / Pending / Completed) ----------
          Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 8,
              // Cria um ChoiceChip para cada opção da lista filters
              children: TaskProvider.filters.map((filter) {
                return ChoiceChip(
                  label: Text(filter),
                  selected: taskProvider.filter == filter,
                  onSelected: (_) => taskProvider.setFilter(filter),
                );
              }).toList(),
            ),
          ),

          // ---------- Filtro por CATEGORIA (dropdown) ----------
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(Icons.folder, size: 20, color: Colors.grey[600]),
                SizedBox(width: 8),
                Text('Category:'),
                SizedBox(width: 8),
                DropdownButton<String>(
                  value: taskProvider.category,
                  // Opções: 'All' + as categorias do modelo
                  // (... = spread operator, "espalha" a lista dentro da outra)
                  items: [TaskProvider.allCategories, ...Task.categories]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) => taskProvider.setCategory(value!),
                ),
              ],
            ),
          ),

          // ---------- Lista com atualizações em TEMPO REAL ----------
          // Expanded: a lista ocupa todo o espaço que sobra na Column
          Expanded(
            // StreamBuilder ouve a stream do Firestore e reconstrói a lista
            // sempre que os dados mudam (mesmo se mudarem noutro telemóvel).
            child: StreamBuilder<List<Task>>(
              stream: taskProvider.tasksStream,
              builder: (context, snapshot) {
                // 1) A carregar (ainda não chegou o primeiro resultado)
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                // 2) Erro: distinguimos falta de permissões (Security Rules)
                //    de problemas de rede, para dar uma mensagem útil.
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final isPermissionError =
                      error is FirebaseException &&
                      error.code == 'permission-denied';
                  return ErrorView(
                    icon: isPermissionError ? Icons.lock : Icons.cloud_off,
                    message: isPermissionError
                        ? 'You do not have permission to read the tasks.'
                        : 'Could not load tasks.\n'
                              'Check your internet connection and try again.',
                  );
                }

                // 3) Dados: aplica o filtro de categoria (feito localmente)
                final tasks = taskProvider.filterByCategory(
                  snapshot.data ?? [],
                );

                // 4) Lista vazia: mensagem diferente se for por causa dos
                //    filtros ou se não existir nenhuma tarefa.
                if (tasks.isEmpty) {
                  final isFiltered =
                      taskProvider.filter != 'All' ||
                      taskProvider.category != TaskProvider.allCategories;
                  return ErrorView(
                    icon: Icons.task_alt,
                    message: isFiltered
                        ? 'No tasks match these filters.'
                        : 'No tasks yet.\nTap + to create your first task!',
                  );
                }

                // 5) Mostra a lista.
                // ListView.builder só constrói os itens visíveis no ecrã
                // (mais eficiente do que construir todos de uma vez).
                return ListView.builder(
                  // Espaço no fundo para o botão + não tapar o último item
                  padding: EdgeInsets.only(bottom: 80),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return TaskCard(
                      task: task,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TaskDetailScreen(task: task),
                          ),
                        );
                      },
                      // Checkbox -> alterna concluída/pendente.
                      // Não é preciso atualizar a lista à mão: a stream do
                      // Firestore emite a lista nova automaticamente.
                      onToggle: () async {
                        try {
                          await taskProvider.toggleComplete(task);
                        } on FirebaseException catch (e) {
                          // context.mounted: só mostra o diálogo se o widget
                          // ainda estiver no ecrã depois do await.
                          if (context.mounted) {
                            showErrorDialog(
                              context,
                              'Failed to update task: ${e.message}',
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            showErrorDialog(
                              context,
                              'An unexpected error occurred',
                            );
                          }
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Botão + -> abre o formulário vazio (sem task = modo CRIAR)
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => TaskFormScreen()),
          );
        },
        child: Icon(Icons.add),
      ),
    );
  }
}
