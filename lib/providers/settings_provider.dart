// ============================================================================
// providers/settings_provider.dart — DEFINIÇÕES DO UTILIZADOR
// Guarda o TEMA (System / Light / Dark) e a CIDADE do tempo.
// Ficam no Firestore em users/{uid}/settings/preferences, por isso
// acompanham o utilizador em qualquer telemóvel.
// O main.dart usa o themeMode no MaterialApp (dark mode) e passa a cidade
// ao WeatherProvider.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart'; // ThemeMode e ChangeNotifier

import '../models/api_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';

class SettingsProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  StreamSubscription<Map<String, dynamic>>? _subscription;
  String? _userId;

  // Valores por defeito (antes do login ou se ainda não houver definições)
  ThemeMode _themeMode = ThemeMode.system; // segue o tema do telemóvel
  String _city = AppConstants.defaultCity;
  double _latitude = AppConstants.defaultLatitude;
  double _longitude = AppConstants.defaultLongitude;

  ThemeMode get themeMode => _themeMode;
  String get city => _city;
  double get latitude => _latitude;
  double get longitude => _longitude;

  // Chamado pelo ProxyProvider (main.dart) no login e no logout
  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _subscription?.cancel();
    _subscription = null;

    if (userId == null) {
      _resetDefaults();
    } else {
      // Ouve as definições em tempo real
      _subscription = _firestoreService
          .getSettings(userId)
          .listen((data) {
            _apply(data);
            notifyListeners();
          }, onError: (_) {});
    }
    // Avisa depois do build atual (estamos dentro de um update do Proxy)
    Future.microtask(notifyListeners);
  }

  // Map do Firestore -> valores do provider
  void _apply(Map<String, dynamic> data) {
    // 'dark' -> ThemeMode.dark (se não existir, segue o sistema)
    _themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == data['themeMode'],
      orElse: () => ThemeMode.system,
    );
    _city = data['city'] ?? AppConstants.defaultCity;
    _latitude =
        (data['latitude'] as num?)?.toDouble() ?? AppConstants.defaultLatitude;
    _longitude =
        (data['longitude'] as num?)?.toDouble() ??
        AppConstants.defaultLongitude;
  }

  void _resetDefaults() {
    _themeMode = ThemeMode.system;
    _city = AppConstants.defaultCity;
    _latitude = AppConstants.defaultLatitude;
    _longitude = AppConstants.defaultLongitude;
  }

  // ---------- Alterar definições ----------
  // Primeiro muda no ecrã (notifyListeners) e só depois grava.

  Future<void> setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
    return _save({'themeMode': mode.name});
  }

  Future<void> setCity(City city) {
    _city = city.name;
    _latitude = city.latitude;
    _longitude = city.longitude;
    notifyListeners();
    return _save({
      'city': city.name,
      'latitude': city.latitude,
      'longitude': city.longitude,
    });
  }

  // Botão "Send a test notification" das definições
  Future<void> sendTestNotification() => NotificationService.instance.showNow(
    'Task Manager',
    'Notifications are working!',
  );

  Future<void> _save(Map<String, dynamic> data) async {
    if (_userId == null) return;
    try {
      await _firestoreService.saveSettings(_userId!, data);
    } catch (_) {
      // Sem internet: o Firestore envia quando a ligação voltar
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
