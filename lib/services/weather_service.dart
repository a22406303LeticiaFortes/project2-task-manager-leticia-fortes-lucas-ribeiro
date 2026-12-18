// ============================================================================
// services/weather_service.dart — API EXTERNA (Open-Meteo) — BÓNUS
// Vai buscar o tempo atual em Lisboa por HTTP e converte o JSON num objeto.
// A Open-Meteo é gratuita e não precisa de chave de API.
// ============================================================================

import 'dart:convert';

import 'package:http/http.dart' as http;

// Modelo com o tempo atual devolvido pela Open-Meteo
class Weather {
  final double temperature; // Graus Celsius
  final int weatherCode; // Código WMO do estado do tempo

  Weather({required this.temperature, required this.weatherCode});

  // JSON -> objeto Weather.
  // "as num" + toDouble(): a API pode mandar 18 (int) ou 18.5 (double).
  factory Weather.fromJson(Map<String, dynamic> json) {
    return Weather(
      temperature: (json['temperature'] as num).toDouble(),
      weatherCode: json['weathercode'] as int,
    );
  }

  // Getter calculado: traduz o código WMO num texto simples.
  // Os códigos estão organizados por intervalos (0 céu limpo, 1-3 nuvens,
  // 45-48 nevoeiro, 51-67 chuva, 71-77 neve, 80-82 aguaceiros, 95+ trovoada).
  String get description {
    if (weatherCode == 0) return 'Clear sky';
    if (weatherCode <= 3) return 'Partly cloudy';
    if (weatherCode <= 48) return 'Fog';
    if (weatherCode <= 67) return 'Rain';
    if (weatherCode <= 77) return 'Snow';
    if (weatherCode <= 82) return 'Showers';
    return 'Thunderstorm';
  }

  // Bom tempo para tarefas ao ar livre = céu limpo ou poucas nuvens
  // (sem chuva, neve nem trovoada).
  bool get isGoodForOutdoor => weatherCode <= 3;
}

class WeatherService {
  // URL com as coordenadas de Lisboa e o pedido do tempo atual.
  // Strings seguidas em Dart são concatenadas automaticamente.
  static const String _url =
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=38.72&longitude=-9.14&current_weather=true';

  // async + Future: o pedido demora, a UI não fica bloqueada à espera.
  Future<Weather> fetchWeather() async {
    try {
      // GET com timeout de 10 s para não ficar pendurado sem rede
      final response = await http
          .get(Uri.parse(_url))
          .timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Os dados que interessam estão dentro de "current_weather"
        return Weather.fromJson(data['current_weather']);
      } else {
        throw Exception('Weather service error (${response.statusCode})');
      }
    } catch (e) {
      // Qualquer falha (sem rede, timeout, JSON inválido) vira uma mensagem
      // simples. O FutureBuilder no WeatherCard mostra o estado de erro.
      throw Exception('Could not load weather. Check your connection.');
    }
  }
}
