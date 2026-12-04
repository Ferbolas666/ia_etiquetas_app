import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/modelo_etiqueta.dart';
import '../../models/sessao.dart';
import '../../services/impressao_service.dart';
import '../../services/modelos_service.dart';
import '../../services/zpl_etiqueta.dart';

class PreviewModeloDialog extends StatefulWidget {
  final Sessao sessao;
  final ModeloEtiqueta modelo;
  final bool iniciarEdicao;
  final ModelosService? modelosService;
  final ImpressaoService? impressaoService;

  const PreviewModeloDialog({
    super.key,
    required this.sessao,
    required this.modelo,
    this.iniciarEdicao = false,
    this.modelosService,
    this.impressaoService,
  });

  @override
  State<PreviewModeloDialog> createState() => _PreviewModeloDialogState();
}

class _PreviewModeloDialogState extends State<PreviewModeloDialog> {
  late final ModelosService _modelosService;
  late final ImpressaoService _impressaoService;
  late final bool _disposeModelosService;
  late final bool _disposeImpressaoService;
  late Future<Uint8List> _future;
  late Map<String, String> _valores;
  late bool _editando;
  bool _imprimindo = false;
  bool _erroImpressao = false;
  String? _mensagemImpressao;

  @override
  void initState() {
    super.initState();
    _disposeModelosService = widget.modelosService == null;
    _disposeImpressaoService = widget.impressaoService == null;
    _modelosService = widget.modelosService ?? ModelosService();
    _impressaoService = widget.impressaoService ?? ImpressaoService();
    _editando = widget.iniciarEdicao;
    _valores = {
      for (final campo in camposEditaveisModelo(widget.modelo))
        campo.chave: campo.valorInicial,
    };
    _future = _modelosService.previewPNG(
      widget.sessao,
      widget.modelo.id,
      valores: _valores,
    );
  }

  @override
  void dispose() {
    if (_disposeModelosService) _modelosService.dispose();
    if (_disposeImpressaoService) _impressaoService.dispose();
    super.dispose();
  }

  void _atualizarPreview() {
    setState(() {
      _mensagemImpressao = null;
      _future = _modelosService.previewPNG(
        widget.sessao,
        widget.modelo.id,
        valores: Map.of(_valores),
      );
    });
  }

  Future<void> _imprimir() async {
    if (_imprimindo) return;
    final impressoraId = widget.modelo.impressoraId;
    if (impressoraId == null || impressoraId.isEmpty) {
      setState(() {
        _erroImpressao = true;
        _mensagemImpressao = 'Este modelo não possui uma impressora vinculada.';
      });
      return;
    }
    if (widget.modelo.linguagem?.toUpperCase() != 'ZPL') {
      setState(() {
        _erroImpressao = true;
        _mensagemImpressao =
            'A impressão pelo aplicativo está disponível para modelos ZPL.';
      });
      return;
    }

    late final String zpl;
    try {
      zpl = gerarZpl(widget.modelo, _valores);
    } on FormatException catch (erro) {
      setState(() {
        _erroImpressao = true;
        _mensagemImpressao = erro.message;
      });
      return;
    }

    setState(() {
      _imprimindo = true;
      _mensagemImpressao = null;
    });
    try {
      final mensagem = await _impressaoService.imprimir(
        sessao: widget.sessao,
        impressoraId: impressoraId,
        zpl: zpl,
      );
      if (!mounted) return;
      setState(() {
        _erroImpressao = false;
        _mensagemImpressao = mensagem;
      });
    } on ImpressaoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erroImpressao = true;
        _mensagemImpressao = erro.mensagem;
      });
    } finally {
      if (mounted) setState(() => _imprimindo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: SingleChildScrollView(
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
                height: 230,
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
              if (_editando) ...[
                const SizedBox(height: 8),
                for (final campo in camposEditaveisModelo(widget.modelo))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      key: ValueKey('campo-${campo.chave}'),
                      initialValue: _valores[campo.chave] ?? '',
                      onChanged: (value) => _valores[campo.chave] = value,
                      decoration: InputDecoration(
                        labelText: campo.rotulo,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                if (camposEditaveisModelo(widget.modelo).isEmpty)
                  const Text('Este modelo não possui campos editáveis.'),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _atualizarPreview,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Atualizar prévia'),
                  ),
                ),
              ],
              if (_mensagemImpressao != null) ...[
                const SizedBox(height: 8),
                Text(
                  _mensagemImpressao!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _erroImpressao ? Colors.red : Colors.green,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!_editando)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _editando = true),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar e imprimir'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _imprimindo ? null : _imprimir,
                      icon: _imprimindo
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print_outlined),
                      label: Text(
                        _imprimindo ? 'Enviando...' : 'Imprimir etiqueta',
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fechar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
