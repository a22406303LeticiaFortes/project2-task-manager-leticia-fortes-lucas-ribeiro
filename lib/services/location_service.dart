// ============================================================================
// services/location_service.dart — FUNCIONALIDADE NATIVA: GPS
// Usa o plugin geolocator para:
//   - obter a localização atual (guardar o local de uma tarefa)
//   - ouvir as mudanças de localização (lembretes por localização)
//   - calcular a distância entre dois pontos
// Este é o ÚNICO ficheiro que fala com o geolocator.
// ============================================================================

import 'package:geolocator/geolocator.dart';

import '../utils/app_exception.dart';
import '../utils/constants.dart';

class LocationService {
  // Verifica se o GPS está ligado e se a app tem autorização.
  // ask = true -> pede a autorização ao utilizador se ainda não a tiver.
  // Devolve true se podemos usar a localização.
  Future<bool> hasPermission({bool ask = false}) async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ask) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  // Localização atual do dispositivo (pede autorização se for preciso)
  Future<Position> getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw AppException('Location is turned off. Turn it on and try again.');
    }
    if (!await hasPermission(ask: true)) {
      throw AppException(
        'Permission denied. Allow location access in the device settings.',
      );
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  // Stream que emite uma posição nova sempre que o dispositivo se move
  // mais de locationDistanceFilter metros
  Stream<Position> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: AppConstants.locationDistanceFilter,
      ),
    );
  }

  // Distância em metros entre dois pontos
  double distanceBetween(
    double fromLatitude,
    double fromLongitude,
    double toLatitude,
    double toLongitude,
  ) {
    return Geolocator.distanceBetween(
      fromLatitude,
      fromLongitude,
      toLatitude,
      toLongitude,
    );
  }
}
