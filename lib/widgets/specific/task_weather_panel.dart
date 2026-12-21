// ============================================================================
// widgets/specific/task_weather_panel.dart — TEMPO DE UMA TAREFA AO AR LIVRE
// No detalhe da tarefa mostra: previsão para a data limite, melhor hora e,
// se houver mau tempo, o botão para REAGENDAR para um dia melhor.
// Recebe os dados por parâmetros e avisa o ecrã pelo callback onReschedule.
// ============================================================================

import 'package:flutter/material.dart';

import '../../models/api_model.dart';
import '../../utils/helpers.dart';

class TaskWeatherPanel extends StatelessWidget {
  final String city;
  final DateTime dueDate;
  final DailyForecast? day; // null = data fora dos 7 dias de previsão
  final HourlyForecast? bestTime;
  final Map<String, dynamic>? savedWeather; // Previsão guardada na tarefa
  final bool isCompleted;
  final DateTime? suggestedDate; // Próximo dia com bom tempo
  final ValueChanged<DateTime> onReschedule;

  const TaskWeatherPanel({
    super.key,
    required this.city,
    required this.dueDate,
    required this.day,
    required this.bestTime,
    required this.savedWeather,
    required this.isCompleted,
    required this.suggestedDate,
    required this.onReschedule,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];

    if (day == null) {
      // Ainda sem previsão para esse dia
      children.add(
        Text(
          'No forecast for ${formatDate(dueDate)} yet '
          '(the forecast covers the next 7 days).',
        ),
      );
      if (savedWeather != null && savedWeather!['description'] != null) {
        children.add(
          Text(
            'Saved forecast: ${savedWeather!['description']}',
            style: TextStyle(color: Colors.grey),
          ),
        );
      }
    } else {
      final forecast = day!;
      children.add(
        Text(
          '${formatDate(forecast.date)} in $city: ${forecast.description}, '
          '${forecast.minTemp.round()}–${forecast.maxTemp.round()}°C, '
          'rain ${forecast.precipitationProbability}%',
        ),
      );

      if (bestTime != null) {
        children.add(
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Best time: ${formatTime(bestTime!.time)} '
              '(${bestTime!.temperature.round()}°C, '
              'rain ${bestTime!.precipitationProbability}%)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      }

      if (!isCompleted && forecast.isBadForOutdoor) {
        children.add(
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Bad weather expected for this outdoor task.',
              style: TextStyle(color: Colors.red),
            ),
          ),
        );
        // Sugestão de reagendamento
        if (suggestedDate != null) {
          children.add(
            Padding(
              padding: EdgeInsets.only(top: 6),
              child: OutlinedButton.icon(
                onPressed: () => onReschedule(suggestedDate!),
                icon: Icon(Icons.event_repeat),
                label: Text('Reschedule to ${formatDate(suggestedDate!)}'),
              ),
            ),
          );
        }
      } else if (!isCompleted) {
        children.add(
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Good day for this task',
              style: TextStyle(color: Colors.green),
            ),
          ),
        );
      }
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_sunny_outlined),
                SizedBox(width: 8),
                Text('Weather', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}
