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
}
