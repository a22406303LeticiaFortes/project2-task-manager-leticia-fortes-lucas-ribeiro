// ============================================================================
// screens/home_screen.dart — ECRÃ PRINCIPAL (lista de tarefas)
// Mostra: tempo em Lisboa, filtros (estado + categoria) e a lista de
// tarefas em TEMPO REAL. Botão + para criar tarefa.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/api_model.dart';
import '../../models/task_model.dart';
import '../../providers/data_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/weather_provider.dart';
import '../../utils/app_exception.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/error_widget.dart';
import '../../widgets/specific/city_search_dialog.dart';
import '../../widgets/specific/task_card.dart';
import '../../widgets/specific/weather_card.dart';
import '../detail/task_detail_screen.dart';
import '../detail/task_form_screen.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'projects_screen.dart';
import 'search_screen.dart';
import 'shared_tasks_screen.dart';

// Stateless: o ecrã não guarda estado próprio, todo o estado (filtros e
// stream) vive no DataProvider.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Abre a pesquisa de cidades (API) e guarda a cidade nas definições
  // (o WeatherProvider recebe-a através do ProxyProvider no main.dart)
  Future<void> _chooseCity(BuildContext context) async {
    final weather = context.read<WeatherProvider>();
    final settings = context.read<SettingsProvider>();
    final city = await showDialog<City>(
      context: context,
      builder: (context) => CitySearchDialog(onSearch: weather.searchCities),
    );
    if (city != null) await settings.setCity(city);
  }

  @override
  Widget build(BuildContext context) {
    // context.watch = lê o provider E fica a ouvir: quando o provider chama
    // notifyListeners() (ex.: mudar filtro), este build volta a correr.
    final dataProvider = context.watch<DataProvider>();
    final weather = context.watch<WeatherProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('My Tasks'),
        // Ícone que abre o ecrã de perfil
        actions: [
          // Ícone que abre a pesquisa
          IconButton(
            icon: Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SearchScreen()),
            ),
          ),
          // Ícone que abre as tarefas partilhadas comigo
          IconButton(
            icon: Icon(Icons.people),
            tooltip: 'Shared with me',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SharedTasksScreen()),
            ),
          ),
          // Ícone que abre o ecrã de projetos
          IconButton(
            icon: Icon(Icons.folder_copy),
            tooltip: 'Projects',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProjectsScreen()),
            ),
          ),
          // Ícone que abre as definições (tema, cidade, notificações)
          IconButton(
            icon: Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
          ),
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
          // Tempo via API Open-Meteo (dados do WeatherProvider)
          WeatherCard(
            city: weather.city,
            current: weather.forecast?.current,
            bestTimeToday: weather.bestTimeFor(DateTime.now()),
            airQuality: weather.airQuality,
            isLoading: weather.isLoading,
            isOffline: weather.isOffline,
            updatedAt: weather.updatedAt,
            error: weather.error,
            onRefresh: () => weather.load(forceRefresh: true),
            onChangeCity: () => _chooseCity(context),
          ),

          // ---------- Filtro por ESTADO (All / Pending / Completed) ----------
          Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Wrap(
              spacing: 8,
              // Cria um ChoiceChip para cada opção da lista filters
              children: DataProvider.filters.map((filter) {
                return ChoiceChip(
                  label: Text(filter),
                  selected: dataProvider.filter == filter,
                  onSelected: (_) => dataProvider.setFilter(filter),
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
                  value: dataProvider.category,
                  // Opções: 'All' + as categorias do modelo
                  // (... = spread operator, "espalha" a lista dentro da outra)
                  items: [DataProvider.allCategories, ...Task.categories]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) => dataProvider.setCategory(value!),
                ),
              ],
            ),
          ),

          // ---------- Filtro por PROJETO (dropdown) ----------
          // Só aparece se o utilizador já tiver criado projetos
          if (dataProvider.projects.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(Icons.folder_copy, size: 20, color: Colors.grey[600]),
                  SizedBox(width: 8),
                  Text('Project:'),
                  SizedBox(width: 8),
                  // String? : null = todos os projetos
                  DropdownButton<String?>(
                    value: dataProvider.projectId,
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All'),
                      ),
                      ...dataProvider.projects.map(
                            (p) => DropdownMenuItem<String?>(
                          value: p.id,
                          child: Text(p.name),
                        ),
                      ),
                    ],
                    onChanged: (value) => dataProvider.setProject(value),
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
              stream: dataProvider.tasksStream,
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
                      error is AppException && error.isPermissionDenied;
                  return ErrorView(
                    icon: isPermissionError ? Icons.lock : Icons.cloud_off,
                    message: isPermissionError
                        ? 'You do not have permission to read the tasks.'
                        : 'Could not load tasks.\n'
                        'Check your internet connection and try again.',
                  );
                }

                // 3) Dados: aplica os filtros de categoria e projeto
                //    (feitos localmente)
                final allTasks = snapshot.data ?? [];
                final tasks = dataProvider.filterTasks(allTasks);
                // PAGINAÇÃO: se veio uma página cheia, pode haver mais
                final hasMore = allTasks.length >= dataProvider.limit;

                // 4) Lista vazia: mensagem diferente se for por causa dos
                //    filtros ou se não existir nenhuma tarefa.
                if (tasks.isEmpty) {
                  final isFiltered =
                      dataProvider.filter != 'All' ||
                          dataProvider.category != DataProvider.allCategories ||
                          dataProvider.projectId != null;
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
                // PULL-TO-REFRESH: puxar a lista para baixo volta à
                // 1.ª página e atualiza o tempo (API)
                return RefreshIndicator(
                  onRefresh: () async {
                    dataProvider.refresh();
                    await weather.load(forceRefresh: true);
                  },
                  child: ListView.builder(
                    // Deixa puxar mesmo quando a lista é curta
                    physics: AlwaysScrollableScrollPhysics(),
                    // Espaço no fundo para o botão + não tapar o último item
                    padding: EdgeInsets.only(bottom: 80),
                    // +1 para o botão "Load more" no fim (se houver mais)
                    itemCount: tasks.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == tasks.length) {
                        return Padding(
                          padding: EdgeInsets.all(12),
                          child: OutlinedButton.icon(
                            onPressed: dataProvider.loadMore,
                            icon: Icon(Icons.expand_more),
                            label: Text('Load more'),
                          ),
                        );
                      }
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
                            await dataProvider.toggleComplete(task);
                          } on AppException catch (e) {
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
                  ),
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
