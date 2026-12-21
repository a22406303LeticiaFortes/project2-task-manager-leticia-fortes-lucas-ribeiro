// ============================================================================
// utils/app_exception.dart — ERRO COM MENSAGEM PARA O UTILIZADOR
// Os services lançam AppException em vez dos erros "crus" do Firebase,
// para os ecrãs poderem mostrar uma mensagem simples (e.toString()).
// Assim os ecrãs não precisam de conhecer o Firebase (Clean Architecture).
// code (opcional) guarda o tipo de erro, ex.: 'permission-denied'.
// ============================================================================

class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, {this.code});

  bool get isPermissionDenied => code == 'permission-denied';

  @override
  String toString() => message;
}
