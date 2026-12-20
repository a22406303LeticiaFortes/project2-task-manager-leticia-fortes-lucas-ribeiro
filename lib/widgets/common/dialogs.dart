// ============================================================================
// widgets/common/dialogs.dart — DIÁLOGOS E MENSAGENS REUTILIZÁVEIS
// Diálogos de erro/confirmação e SnackBars usados em toda a app.
// ============================================================================

import 'package:flutter/material.dart';

// Diálogo de erro usado em toda a app (falhas do Firestore, validações).
void showErrorDialog(BuildContext context, String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Error'),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('OK')),
      ],
    ),
  );
}

// Diálogo de confirmação (ex.: apagar ou guardar alterações).
// Devolve Future<bool>: true se o utilizador confirmar.
// Parâmetros entre {} são nomeados; confirmText e confirmColor têm valores
// por defeito, por isso são opcionais.
Future<bool> showConfirmDialog(
    BuildContext context, {
      required String title,
      required String message,
      String confirmText = 'Confirm',
      Color confirmColor = Colors.indigo,
    }) async {
  // showDialog<bool> espera pelo valor passado em Navigator.pop
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
          ),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  // Se o utilizador fechar o diálogo tocando fora, result é null -> false
  return result ?? false;
}

// Mensagem verde de sucesso no fundo do ecrã
void showSuccessSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: Colors.green),
  );
}

// Mensagem laranja quando a alteração ficou guardada no dispositivo mas
// ainda não chegou ao servidor (o _write do serviço devolveu false).
void showOfflineSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'You are offline. The change was saved on this device '
            'and will sync when the connection returns.',
      ),
      backgroundColor: Colors.orange,
    ),
  );
}