// ============================================================================
// models/api_model.dart — MODELOS DA API (Open-Meteo)
// Convertem o JSON das 3 endpoints em objetos Dart:
//   1. Previsão do tempo  -> WeatherForecast (atual + por hora + por dia)
//   2. Pesquisa de cidades -> City
//   3. Qualidade do ar     -> AirQuality
// ============================================================================

import '../utils/helpers.dart';

// Resultado de um pedido à API: os dados + se vieram da CACHE local
// porque a API falhou (sem internet, limite de pedidos, erro do servidor)
class ApiResponse<T> {
  final T data;
  final bool isOffline;
  final DateTime updatedAt; // Quando os dados foram recebidos da API

  ApiResponse(this.data, {this.isOffline = false, required this.updatedAt});
}

// A API pode mandar 18 (int), 18.5 (double) ou null
double _toDouble(dynamic value) => (value as num?)?.toDouble() ?? 0;
int _toInt(dynamic value) => (value as num?)?.round() ?? 0;

// Códigos WMO usados pela Open-Meteo -> texto simples
String weatherDescription(int code) {
  if (code == 0) return 'Clear sky';
  if (code <= 3) return 'Partly cloudy';
  if (code <= 48) return 'Fog';
  if (code <= 57) return 'Drizzle';
  if (code <= 67) return 'Rain';
  if (code <= 77) return 'Snow';
  if (code <= 82) return 'Showers';
  return 'Thunderstorm';
}

// ---------- Endpoint 1 (forecast): tempo atual ----------
class CurrentWeather {
  final double temperature;
  final int weatherCode;

  CurrentWeather({required this.temperature, required this.weatherCode});

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: _toDouble(json['temperature_2m']),
      weatherCode: _toInt(json['weather_code']),
    );
  }

  String get description => weatherDescription(weatherCode);
  // Céu limpo ou poucas nuvens
  bool get isGoodForOutdoor => weatherCode <= 3;
}

// ---------- Endpoint 1 (forecast): uma hora da previsão ----------
class HourlyForecast {
  final DateTime time;
  final double temperature;
  final int precipitationProbability; // Probabilidade de chuva (%)
  final int weatherCode;

  HourlyForecast({
    required this.time,
    required this.temperature,
    required this.precipitationProbability,
    required this.weatherCode,
  });
}

// ---------- Endpoint 1 (forecast): um dia da previsão ----------
class DailyForecast {
  final DateTime date;
  final int weatherCode;
  final double maxTemp;
  final double minTemp;
  final int precipitationProbability;

  DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.maxTemp,
    required this.minTemp,
    required this.precipitationProbability,
  });

  String get description => weatherDescription(weatherCode);

  // Chuva, neve, trovoada ou probabilidade de chuva alta
  bool get isBadForOutdoor =>
      weatherCode >= 51 || precipitationProbability >= 60;
}

// Resposta completa do endpoint 1 + a lógica usada nas tarefas ao ar livre
class WeatherForecast {
  final CurrentWeather current;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;

  WeatherForecast({
    required this.current,
    required this.hourly,
    required this.daily,
  });

  // A Open-Meteo devolve listas "paralelas": time[i], temperature_2m[i]...
  factory WeatherForecast.fromJson(Map<String, dynamic> json) {
    final hourlyJson = json['hourly'] as Map<String, dynamic>;
    final hourlyTimes = hourlyJson['time'] as List<dynamic>;
    final dailyJson = json['daily'] as Map<String, dynamic>;
    final dailyTimes = dailyJson['time'] as List<dynamic>;

    return WeatherForecast(
      current: CurrentWeather.fromJson(json['current'] as Map<String, dynamic>),
      hourly: [
        for (var i = 0; i < hourlyTimes.length; i++)
          HourlyForecast(
            time: DateTime.parse(hourlyTimes[i] as String),
            temperature: _toDouble((hourlyJson['temperature_2m'] as List)[i]),
            precipitationProbability: _toInt(
              (hourlyJson['precipitation_probability'] as List)[i],
            ),
            weatherCode: _toInt((hourlyJson['weather_code'] as List)[i]),
          ),
      ],
      daily: [
        for (var i = 0; i < dailyTimes.length; i++)
          DailyForecast(
            date: DateTime.parse(dailyTimes[i] as String),
            weatherCode: _toInt((dailyJson['weather_code'] as List)[i]),
            maxTemp: _toDouble((dailyJson['temperature_2m_max'] as List)[i]),
            minTemp: _toDouble((dailyJson['temperature_2m_min'] as List)[i]),
            precipitationProbability: _toInt(
              (dailyJson['precipitation_probability_max'] as List)[i],
            ),
          ),
      ],
    );
  }

  // Previsão de um dia (null se estiver fora dos 7 dias de previsão)
  DailyForecast? dayFor(DateTime date) {
    for (final day in daily) {
      if (isSameDay(day.date, date)) return day;
    }
    return null;
  }

  // MELHOR HORA para uma tarefa ao ar livre: entre as 8h e as 20h,
  // com menos probabilidade de chuva e, em empate, mais calor
  HourlyForecast? bestHourFor(DateTime date) {
    final now = DateTime.now();
    final candidates = hourly
        .where(
          (h) =>
              isSameDay(h.time, date) &&
              h.time.hour >= 8 &&
              h.time.hour <= 20 &&
              h.time.isAfter(now.subtract(Duration(hours: 1))),
        )
        .toList();
    if (candidates.isEmpty) return null;

    candidates.sort((a, b) {
      final byRain = a.precipitationProbability.compareTo(
        b.precipitationProbability,
      );
      return byRain != 0 ? byRain : b.temperature.compareTo(a.temperature);
    });
    return candidates.first;
  }

  // REAGENDAR: primeiro dia depois de [date] com bom tempo
  DateTime? nextGoodDay(DateTime date) {
    for (final day in daily) {
      if (dateOnly(day.date).isAfter(dateOnly(date)) && !day.isBadForOutdoor) {
        return dateOnly(day.date);
      }
    }
    return null;
  }
}

// ---------- Endpoint 2 (geocoding): uma cidade encontrada ----------
class City {
  final String name;
  final String country;
  final String region;
  final double latitude;
  final double longitude;

  City({
    required this.name,
    required this.country,
    required this.region,
    required this.latitude,
    required this.longitude,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      name: json['name'] ?? '',
      country: json['country'] ?? '',
      region: json['admin1'] ?? '',
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
    );
  }

  // Ex.: "Porto, Porto, Portugal"
  String get label =>
      [name, region, country].where((s) => s.isNotEmpty).join(', ');
}

// ---------- Endpoint 3 (air quality): índice europeu de qualidade do ar ----------
class AirQuality {
  final int europeanAqi;

  AirQuality({required this.europeanAqi});

  factory AirQuality.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    return AirQuality(europeanAqi: _toInt(current['european_aqi']));
  }

  String get level {
    if (europeanAqi <= 20) return 'Good';
    if (europeanAqi <= 40) return 'Fair';
    if (europeanAqi <= 60) return 'Moderate';
    if (europeanAqi <= 80) return 'Poor';
    if (europeanAqi <= 100) return 'Very poor';
    return 'Extremely poor';
  }
}
