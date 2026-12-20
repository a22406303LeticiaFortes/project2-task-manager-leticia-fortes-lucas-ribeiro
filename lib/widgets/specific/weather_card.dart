// ============================================================================
// widgets/specific/weather_card.dart — CARTÃO DO TEMPO
// Específico desta app: tempo em Lisboa via API Open-Meteo.
// ============================================================================

import 'package:flutter/material.dart';

import '../../services/weather_service.dart';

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