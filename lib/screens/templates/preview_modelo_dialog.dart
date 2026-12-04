import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/modelo_etiqueta.dart';
import '../../models/sessao.dart';
import '../../services/modelos_service.dart';

class PreviewModeloDialog extends StatefulWidget {
  final Sessao sessao;
  final ModeloEtiqueta modelo;

  const PreviewModeloDialog({
    super.key,
    required this.sessao,
    required this.modelo,
  });

  @override
  State<PreviewModeloDialog> createState() => _PreviewModeloDialogState();
}

class _PreviewModeloDialogState extends State<PreviewModeloDialog> {
  final _service = ModelosService();
  late Future<Uint8List> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.previewPNG(widget.sessao, widget.modelo.id);
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.modelo.nome,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 360,
                height: 260,
                child: FutureBuilder<Uint8List>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            '${snap.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      );
                    }
                    return InteractiveViewer(
                      maxScale: 5,
                      child: Image.memory(snap.data!, fit: BoxFit.contain),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Fechar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}