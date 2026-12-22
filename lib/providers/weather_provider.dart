// ============================================================================
// providers/weather_provider.dart — ESTADO DO TEMPO (API Open-Meteo)
// Guarda a previsão, a qualidade do ar e a cidade escolhida.
// Os ecrãs usam este provider em vez de chamarem o ApiService diretamente.
// Também tem a lógica das TAREFAS AO AR LIVRE: melhor hora, dia com mau
// tempo e sugestão de novo dia (reagendar).
// ============================================================================

import 'package:flutter/foundation.dart';

import '../models/api_model.dart';
import '../services/api_service.dart';
import '../utils/app_exception.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class WeatherProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  // Cidade da previsão (Lisboa por defeito; vem das definições)
  String _city = AppConstants.defaultCity;
  double _latitude = AppConstants.defaultLatitude;
  double _longitude = AppConstants.defaultLongitude;

  WeatherForecast? _forecast;
  AirQuality? _airQuality;
  bool _isLoading = false;
  bool _isOffline = false; // true = dados da cache (API falhou)
  DateTime? _updatedAt;
  String? _error;

  WeatherProvider() {
    // Carrega logo ao arrancar (microtask: depois de o provider ser criado)
    Future.microtask(load);
  }

  String get city => _city;
  WeatherForecast? get forecast => _forecast;
  AirQuality? get airQuality => _airQuality;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  DateTime? get updatedAt => _updatedAt;
  String? get error => _error;

  // Endpoints 1 e 3: previsão + qualidade do ar
  Future<void> load({bool forceRefresh = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final response = await _apiService.getForecast(
        _latitude,
        _longitude,
        forceRefresh: forceRefresh,
      );
      _forecast = response.data;
      _isOffline = response.isOffline;
      _updatedAt = response.updatedAt;

      // A qualidade do ar é informação extra: a app funciona sem ela
      try {
        final air = await _apiService.getAirQuality(
          _latitude,
          _longitude,
          forceRefresh: forceRefresh,
        );
        _airQuality = air.data;
      } catch (_) {
        _airQuality = null;
      }
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Weather unavailable';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Endpoint 2: pesquisa de cidades (diálogo "Choose a city")
  Future<List<City>> searchCities(String name) async {
    final response = await _apiService.searchCities(name);
    return response.data;
  }

  // Chamado pelo ProxyProvider quando a cidade muda nas definições
  // (SettingsProvider): guarda a nova cidade e volta a carregar a previsão
  void setLocation(String city, double latitude, double longitude) {
    if (city == _city && latitude == _latitude && longitude == _longitude) {
      return;
    }
    _city = city;
    _latitude = latitude;
    _longitude = longitude;
    Future.microtask(load);
  }

  // ---------- Tempo nas TAREFAS ao ar livre ----------

  DailyForecast? dayFor(DateTime date) => _forecast?.dayFor(date);

  HourlyForecast? bestTimeFor(DateTime date) => _forecast?.bestHourFor(date);

  // Novo dia sugerido quando está previsto mau tempo
  DateTime? suggestedDate(DateTime date) => _forecast?.nextGoodDay(date);

  // Previsão guardada DENTRO da tarefa (campo "weather" do enunciado).
  // null se a data estiver fora dos 7 dias de previsão.
  Map<String, dynamic>? snapshotFor(DateTime date) {
    final day = dayFor(date);
    if (day == null) return null;
    final best = bestTimeFor(date);
    return {
      'city': _city,
      'description': day.description,
      'maxTemp': day.maxTemp,
      'minTemp': day.minTemp,
      'precipitationProbability': day.precipitationProbability,
      'bestTime': best != null ? formatTime(best.time) : null,
      'checkedAt': DateTime.now(), // O Firestore guarda como Timestamp
    };
  }
}
