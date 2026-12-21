// ============================================================================
// services/api_service.dart — API REST EXTERNA (Open-Meteo)
// Gratuita e sem chave de API. Usamos 3 endpoints diferentes:
//   1. Previsão do tempo  https://api.open-meteo.com/v1/forecast
//   2. Pesquisa de cidade https://geocoding-api.open-meteo.com/v1/search
//   3. Qualidade do ar    https://air-quality-api.open-meteo.com/v1/air-quality
// As respostas ficam em CACHE no dispositivo (SharedPreferences):
//   - se a cache for recente, nem chamamos a API (menos pedidos)
//   - se a API falhar (sem rede, limite de pedidos, erro), usamos a cache
// ============================================================================

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/api_model.dart';
import '../utils/app_exception.dart';
import '../utils/constants.dart';

class ApiService {
  static const String _forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const String _geocodingUrl =
      'https://geocoding-api.open-meteo.com/v1/search';
  static const String _airQualityUrl =
      'https://air-quality-api.open-meteo.com/v1/air-quality';

  // ---------- Endpoint 1: tempo atual + previsão por hora e por dia ----------
  Future<ApiResponse<WeatherForecast>> getForecast(
    double latitude,
    double longitude, {
    bool forceRefresh = false,
  }) async {
    final uri = Uri.parse(_forecastUrl).replace(
      queryParameters: {
        'latitude': latitude.toStringAsFixed(2),
        'longitude': longitude.toStringAsFixed(2),
        'current': 'temperature_2m,weather_code',
        'hourly': 'temperature_2m,precipitation_probability,weather_code',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,'
            'precipitation_probability_max',
        'timezone': 'auto', // Horas no fuso da cidade
        'forecast_days': '7',
      },
    );
    final response = await _getWithCache(
      uri,
      'forecast_${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}',
      forceRefresh: forceRefresh,
    );
    return ApiResponse(
      WeatherForecast.fromJson(jsonDecode(response.data)),
      isOffline: response.isOffline,
      updatedAt: response.updatedAt,
    );
  }

  // ---------- Endpoint 2: pesquisar cidades pelo nome ----------
  Future<ApiResponse<List<City>>> searchCities(String name) async {
    final uri = Uri.parse(_geocodingUrl).replace(
      queryParameters: {
        'name': name.trim(),
        'count': '5',
        'language': 'en',
        'format': 'json',
      },
    );
    final response = await _getWithCache(
      uri,
      'geocoding_${name.trim().toLowerCase()}',
      // As cidades não mudam: a cache pode durar mais tempo
      cacheFor: Duration(days: 7),
    );
    final json = jsonDecode(response.data) as Map<String, dynamic>;
    final results = (json['results'] as List<dynamic>? ?? [])
        .map((c) => City.fromJson(c as Map<String, dynamic>))
        .toList();
    return ApiResponse(
      results,
      isOffline: response.isOffline,
      updatedAt: response.updatedAt,
    );
  }

  // ---------- Endpoint 3: índice europeu de qualidade do ar ----------
  Future<ApiResponse<AirQuality>> getAirQuality(
    double latitude,
    double longitude, {
    bool forceRefresh = false,
  }) async {
    final uri = Uri.parse(_airQualityUrl).replace(
      queryParameters: {
        'latitude': latitude.toStringAsFixed(2),
        'longitude': longitude.toStringAsFixed(2),
        'current': 'european_aqi',
        'timezone': 'auto',
      },
    );
    final response = await _getWithCache(
      uri,
      'air_${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}',
      forceRefresh: forceRefresh,
    );
    return ApiResponse(
      AirQuality.fromJson(jsonDecode(response.data)),
      isOffline: response.isOffline,
      updatedAt: response.updatedAt,
    );
  }

  // GET com CACHE local (usado pelos 3 endpoints)
  Future<ApiResponse<String>> _getWithCache(
    Uri uri,
    String cacheKey, {
    bool forceRefresh = false,
    Duration cacheFor = AppConstants.apiCacheDuration,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedBody = prefs.getString('api_$cacheKey');
    final cachedTime = prefs.getInt('api_${cacheKey}_time');
    final cachedAt = cachedTime != null
        ? DateTime.fromMillisecondsSinceEpoch(cachedTime)
        : null;

    // 1) Cache recente -> usa-a sem chamar a API
    if (!forceRefresh && cachedBody != null && cachedAt != null) {
      if (DateTime.now().difference(cachedAt) < cacheFor) {
        return ApiResponse(cachedBody, updatedAt: cachedAt);
      }
    }

    try {
      // 2) Pede à API (timeout para não ficar pendurado sem rede)
      final response = await http.get(uri).timeout(AppConstants.apiTimeout);

      if (response.statusCode == 200) {
        final now = DateTime.now();
        await prefs.setString('api_$cacheKey', response.body);
        await prefs.setInt('api_${cacheKey}_time', now.millisecondsSinceEpoch);
        return ApiResponse(response.body, updatedAt: now);
      }
      // 429 = demasiados pedidos (limite da API)
      if (response.statusCode == 429) {
        throw AppException(
          'Too many requests to the weather service. Please try again later.',
        );
      }
      throw AppException('Weather service error (${response.statusCode}).');
    } catch (e) {
      // 3) Falhou -> usa a última resposta guardada, mesmo que antiga
      if (cachedBody != null && cachedAt != null) {
        return ApiResponse(cachedBody, isOffline: true, updatedAt: cachedAt);
      }
      if (e is AppException) rethrow;
      throw AppException(
        'Could not reach the weather service. Check your connection.',
      );
    }
  }
}
