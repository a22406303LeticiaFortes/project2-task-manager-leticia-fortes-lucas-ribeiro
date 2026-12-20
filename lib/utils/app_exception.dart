// ============================================================================
// utils/app_exception.dart — ERRO COM MENSAGEM PARA O UTILIZADOR
// Os services lançam AppException em vez dos erros "crus" do Firebase,
// para os ecrãs poderem mostrar uma mensagem simples (e.toString()).
// ============================================================================

class AppException implements Exception {
  final String message;

  AppException(this.message);

  @override
  String toString() => message;
}
