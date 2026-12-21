// ============================================================================
// widgets/specific/attachment_grid.dart — ANEXOS DE UMA TAREFA
// Mostra as imagens anexadas (URLs do Firebase Storage) em grelha, com o
// botão para adicionar e a barra de progresso durante o upload.
// Tocar numa imagem abre-a em grande; o X remove-a.
// Recebe os dados por parâmetro e avisa o ecrã por callbacks.
// ============================================================================

import 'package:flutter/material.dart';

class AttachmentGrid extends StatelessWidget {
  final List<String> urls; // URLs de download das imagens
  final double? uploadProgress; // null = sem upload a decorrer
  final VoidCallback onAdd;
  final void Function(String url) onRemove;

  const AttachmentGrid({
    super.key,
    required this.urls,
    required this.uploadProgress,
    required this.onAdd,
    required this.onRemove,
  });

  // Mostra a imagem em ecrã inteiro (com zoom)
  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: InteractiveViewer(child: Image.network(url)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Attachments (${urls.length})',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            TextButton.icon(
              // Desativado enquanto há um upload a decorrer
              onPressed: uploadProgress != null ? null : onAdd,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add'),
            ),
          ],
        ),
        // Barra de progresso do upload
        if (uploadProgress != null) ...[
          LinearProgressIndicator(value: uploadProgress),
          const SizedBox(height: 8),
        ],
        if (urls.isEmpty && uploadProgress == null)
          const Text('No attachments yet.'),
        // Grelha com 3 imagens por linha
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true, // Dentro de um ScrollView
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: urls.map((url) {
            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () => _openImage(context, url),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      // Enquanto a imagem carrega mostra um spinner
                      loadingBuilder: (context, child, progress) =>
                          progress == null
                          ? child
                          : const Center(child: CircularProgressIndicator()),
                      errorBuilder: (context, error, stack) =>
                          const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                // Botão X no canto para remover
                Positioned(
                  top: 2,
                  right: 2,
                  child: GestureDetector(
                    onTap: () => onRemove(url),
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close, size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
