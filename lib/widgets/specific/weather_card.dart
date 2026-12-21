// ============================================================================
// widgets/specific/weather_card.dart — CARTÃO DO TEMPO (ecrã principal)
// Mostra o tempo atual, a melhor hora para tarefas ao ar livre hoje e a
// qualidade do ar. Recebe os dados por PARÂMETROS e avisa o ecrã por
// CALLBACKS (não fala com o provider nem com a API).
// ============================================================================

import 'package:flutter/material.dart';

import '../../models/api_model.dart';
import '../../utils/helpers.dart';

class WeatherCard extends StatelessWidget {
  final String city;
  final CurrentWeather? current; // null = ainda não há dados
  final HourlyForecast? bestTimeToday;
  final AirQuality? airQuality;
  final bool isLoading;
  final bool isOffline; // Dados da cache (API falhou)
  final DateTime? updatedAt;
  final String? error;
  final VoidCallback onRefresh;
  final VoidCallback onChangeCity;

  const WeatherCard({
    super.key,
    required this.city,
    required this.current,
    required this.bestTimeToday,
    required this.airQuality,
    required this.isLoading,
    required this.isOffline,
    required this.updatedAt,
    required this.error,
    required this.onRefresh,
    required this.onChangeCity,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (current == null && isLoading) {
      // 1) A carregar
      content = Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Loading weather...'),
        ],
      );
    } else if (current == null) {
      // 2) Erro e sem cache -> botão para tentar de novo
      content = Row(
        children: [
          Icon(Icons.cloud_off, color: Colors.grey),
          SizedBox(width: 12),
          Expanded(child: Text(error ?? 'Weather unavailable')),
          TextButton(onPressed: onRefresh, child: Text('Retry')),
        ],
      );
    } else {
      // 3) Dados (da API ou da cache)
      final weather = current!;
      content = Row(
        children: [
          Icon(
            weather.isGoodForOutdoor ? Icons.wb_sunny : Icons.umbrella,
            color: weather.isGoodForOutdoor ? Colors.orange : Colors.blue,
            size: 36,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$city: ${weather.temperature.round()}°C • ${weather.description}',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  bestTimeToday != null
                      ? 'Best time for outdoor tasks today: '
                            '${formatTime(bestTimeToday!.time)}'
                      : weather.isGoodForOutdoor
                      ? 'Good weather for outdoor tasks'
                      : 'Better to plan indoor tasks',
                  style: TextStyle(fontSize: 12),
                ),
                if (airQuality != null)
                  Text(
                    'Air quality: ${airQuality!.level} '
                    '(AQI ${airQuality!.europeanAqi})',
                    style: TextStyle(fontSize: 12),
                  ),
                // Aviso quando os dados vêm da cache
                if (isOffline && updatedAt != null)
                  Text(
                    'Offline – saved data from ${formatDateTime(updatedAt!)}',
                    style: TextStyle(fontSize: 12, color: Colors.orange),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.location_city),
            tooltip: 'Change city',
            onPressed: onChangeCity,
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            tooltip: 'Refresh weather',
            onPressed: isLoading ? null : onRefresh,
          ),
        ],
      );
    }

    return Card(
      margin: EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(padding: EdgeInsets.all(12), child: content),
    );
  }
}
