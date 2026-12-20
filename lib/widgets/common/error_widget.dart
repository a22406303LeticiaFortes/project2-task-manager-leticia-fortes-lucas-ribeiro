// ============================================================================
// widgets/common/error_widget.dart — MENSAGEM DE ERRO / ESTADO VAZIO
// Ícone + mensagem centrados: erros (sem internet, sem permissão) e lista vazia.
// ============================================================================

import 'package:flutter/material.dart';

// Ecrã "vazio" com ícone + mensagem. Reutilizado para:
// lista vazia, nenhum resultado nos filtros, erro de rede e erro de permissões.
class ErrorView extends StatelessWidget {
  final IconData icon;
  final String message;

  const ErrorView({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 70, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}