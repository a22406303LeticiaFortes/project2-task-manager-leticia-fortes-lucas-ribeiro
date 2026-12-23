// ============================================================================
// utils/constants.dart — CONSTANTES DA APP
// Valores usados em vários ficheiros, guardados num só sítio para ser fácil
// de os encontrar e alterar.
// ============================================================================

class AppConstants {
  // Paginação: quantas tarefas carregar de cada vez ("Load more" traz mais)
  static const int pageSize = 20;

  // Pesquisa: número máximo de resultados
  static const int searchLimit = 20;

  // Imagens: tamanho máximo (px) e qualidade JPEG (compressão antes do upload)
  static const double maxImageSize = 1024;
  static const int imageQuality = 70;

  // Notificações: fuso horário usado para agendar os lembretes
  static const String timeZone = 'Europe/Lisbon';

  // API do tempo (Open-Meteo): cidade por defeito (Lisboa)
  static const String defaultCity = 'Lisbon';
  static const double defaultLatitude = 38.72;
  static const double defaultLongitude = -9.14;

  // Cache das respostas da API e tempo máximo de espera por um pedido
  static const Duration apiCacheDuration = Duration(minutes: 30);
  static const Duration apiTimeout = Duration(seconds: 10);

  // Lembretes por localização: distância (em metros) a que a tarefa
  // conta como "perto" e de quantos em quantos metros o GPS avisa
  static const double locationRadius = 200;
  static const int locationDistanceFilter = 25;
}
