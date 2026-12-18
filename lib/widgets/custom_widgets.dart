// ============================================================================
// widgets/custom_widgets.dart — WIDGETS E FUNÇÕES REUTILIZÁVEIS
// Tudo o que é usado em MAIS DO QUE UM ecrã está aqui, para não repetir
// código (princípio DRY - Don't Repeat Yourself) e manter a UI consistente.
// ============================================================================

import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/weather_service.dart';

// ---------- Helpers ----------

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

// Diálogo de erro usado em toda a app (falhas do Firestore, validações).
void showErrorDialog(BuildContext context, String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Error'),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('OK')),
      ],
    ),
  );
}

// Diálogo de confirmação (ex.: apagar ou guardar alterações).
// Devolve Future<bool>: true se o utilizador confirmar.
// Parâmetros entre {} são nomeados; confirmText e confirmColor têm valores
// por defeito, por isso são opcionais.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Confirm',
  Color confirmColor = Colors.indigo,
}) async {
  // showDialog<bool> espera pelo valor passado em Navigator.pop
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  // Se o utilizador fechar o diálogo tocando fora, result é null -> false
  return result ?? false;
}

// Mensagem verde de sucesso no fundo do ecrã
void showSuccessSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: Colors.green),
  );
}

// Mensagem laranja quando a alteração ficou guardada no dispositivo mas
// ainda não chegou ao servidor (o _write do serviço devolveu false).
void showOfflineSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'You are offline. The change was saved on this device '
        'and will sync when the connection returns.',
      ),
      backgroundColor: Colors.orange,
    ),
  );
}
// ---------- Widgets ----------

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

// Ecrã "vazio" com ícone + mensagem. Reutilizado para:
// lista vazia, nenhum resultado nos filtros, erro de rede e erro de permissões.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 70, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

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
        subtitle: Text(
          '${task.category} • Due ${formatDate(task.dueDate)}'
          '${isOverdue ? ' (overdue)' : ''}',
          style: TextStyle(color: isOverdue ? Colors.red : null),
        ),
        trailing: PriorityChip(priority: task.priority),
        onTap: onTap,
      ),
    );
  }
}

// Cartão com o tempo em Lisboa, para ajudar a planear tarefas ao ar livre.
// É Stateful porque guarda o Future do pedido e permite recarregá-lo.
class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  final WeatherService _weatherService = WeatherService();
  late Future<Weather> _futureWeather;

  @override
  void initState() {
    super.initState();
    // O pedido é feito UMA vez no initState e guardado numa variável.
    // Se o fizéssemos dentro do build, repetia-se a cada reconstrução
    // (ex.: sempre que mudamos um filtro na lista).
    _futureWeather = _weatherService.fetchWeather();
  }

  // Botões "Retry" e "Refresh": novo pedido + setState para redesenhar
  void _reload() {
    setState(() => _futureWeather = _weatherService.fetchWeather());
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: EdgeInsets.all(12),
        // FutureBuilder desenha a UI conforme o estado do Future:
        // a carregar -> erro -> dados
        child: FutureBuilder<Weather>(
          future: _futureWeather,
          builder: (context, snapshot) {
            // 1) A carregar
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Row(
                children: [
                  SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Loading weather...'),
                ],
              );
            }

            // 2) Erro (sem rede, API em baixo...) -> botão para tentar de novo
            if (snapshot.hasError) {
              return Row(
                children: [
                  Icon(Icons.cloud_off, color: Colors.grey),
                  SizedBox(width: 12),
                  Expanded(child: Text('Weather unavailable')),
                  TextButton(onPressed: _reload, child: Text('Retry')),
                ],
              );
            }

            // 3) Dados recebidos ("!" porque aqui temos a certeza que existem)
            final weather = snapshot.data!;
            return Row(
              children: [
                Icon(
                  weather.isGoodForOutdoor ? Icons.wb_sunny : Icons.umbrella,
                  color: weather.isGoodForOutdoor ? Colors.orange : Colors.blue,
                  size: 32,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lisbon: ${weather.temperature.round()}°C • ${weather.description}',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      // Sugestão útil ligada ao tema da app (gestão de tarefas)
                      Text(
                        weather.isGoodForOutdoor
                            ? 'Good day for outdoor tasks'
                            : 'Better to plan indoor tasks',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(icon: Icon(Icons.refresh), onPressed: _reload),
              ],
            );
          },
        ),
      ),
    );
  }
}
