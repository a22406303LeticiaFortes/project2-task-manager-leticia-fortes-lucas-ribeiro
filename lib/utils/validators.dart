// ============================================================================
// utils/validators.dart — VALIDAÇÃO DOS FORMULÁRIOS
// Funções usadas no "validator:" dos TextFormField (login e registo).
// Devolvem null se o valor é válido, ou a mensagem de erro a mostrar.
// ============================================================================

class Validators {
  // Formato simples de email: texto@dominio.ext
  static final RegExp _emailRegex = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  // O Firebase exige pelo menos 6 caracteres
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 6) {
      return 'Password must have at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your name';
    }
    return null;
  }
}
