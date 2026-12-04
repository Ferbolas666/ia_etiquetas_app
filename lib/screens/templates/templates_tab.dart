import 'package:flutter/material.dart';

import '../../models/modelo_etiqueta.dart';
import '../../models/sessao.dart';
import '../../services/modelos_service.dart';
import '../login/login_screen.dart';
import 'preview_modelo_dialog.dart';

const _surface = Color(0xFF11161F);
const _border = Color(0xFF222A38);
const _text = Color(0xFFF8FAFC);
const _muted = Color(0xFF7C8899);

enum _Filtro { todos, ativos, inativos }

class TemplatesTab extends StatefulWidget {
  final Sessao sessao;
  final bool ativo;
  final ValueChanged<int?>? onCarregado;
  final ModelosService? service;

  const TemplatesTab({
    super.key,
    required this.sessao,
    this.ativo = true,
    this.onCarregado,
    this.service,
  });

  @override
  State<TemplatesTab> createState() => _TemplatesTabState();
}

class _TemplatesTabState extends State<TemplatesTab> {
  late final _service = widget.service ?? ModelosService();
  List<ModeloEtiqueta>? _modelos;
  ModelosException? _erro;
  bool _carregando = false;
  String _busca = '';
  _Filtro _filtro = _Filtro.todos;

  @override
  void initState() {
    super.initState();
    if (widget.ativo) _carregar();
  }

  @override
  void didUpdateWidget(covariant TemplatesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ativo && !oldWidget.ativo && _modelos == null && _erro == null) {
      _carregar();
    }
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    if (_carregando) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final modelos = await _service.listar(widget.sessao);
      if (!mounted) return;
      setState(() => _modelos = modelos);
      widget.onCarregado?.call(modelos.length);
    } on ModelosException catch (erro) {
      if (!mounted) return;
      setState(() {
        _modelos = null;
        _erro = erro;
      });
      widget.onCarregado?.call(null);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  void _abrirPreview(ModeloEtiqueta modelo, {bool iniciarEdicao = false}) {
    showDialog(
      context: context,
      builder: (_) => PreviewModeloDialog(
        sessao: widget.sessao,
        modelo: modelo,
        iniciarEdicao: iniciarEdicao,
        modelosService: _service,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cozinha = widget.sessao.usuario.cozinhaId;
    final modelos = _modelos;
    final busca = _busca.trim().toLowerCase();
    final filtrados = modelos?.where((modelo) {
      if (_filtro == _Filtro.ativos && !modelo.ativo) return false;
      if (_filtro == _Filtro.inativos && modelo.ativo) return false;
      return '${modelo.nome} ${modelo.codigo}'.toLowerCase().contains(busca);
    }).toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Modelos',
                    style: TextStyle(
                      color: _text,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Atualizar modelos',
                  onPressed: _carregando ? null : _carregar,
                  icon: const Icon(Icons.refresh, color: _text),
                ),
              ],
            ),
            if (modelos != null)
              Text(
                '${modelos.length} modelos disponíveis',
                style: const TextStyle(color: _muted, fontSize: 14),
              ),
            const SizedBox(height: 20),
            TextField(
              onChanged: (value) => setState(() => _busca = value),
              style: const TextStyle(color: _text),
              decoration: InputDecoration(
                hintText: 'Buscar modelos...',
                hintStyle: const TextStyle(color: _muted),
                prefixIcon: const Icon(Icons.search, color: _muted),
                filled: true,
                fillColor: _surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (filtro, label) in [
                  (_Filtro.todos, 'Todos'),
                  (_Filtro.ativos, 'Ativos'),
                  (_Filtro.inativos, 'Inativos'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _filtro == filtro,
                    onSelected: (_) => setState(() => _filtro = filtro),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_carregando)
              const Center(child: CircularProgressIndicator())
            else if (_erro case final erro?)
              Column(
                children: [
                  Text(erro.mensagem, style: const TextStyle(color: _text)),
                  const SizedBox(height: 8),
                  if (erro.sessaoExpirada)
                    TextButton(
                      onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false,
                      ),
                      child: const Text('Voltar ao login'),
                    )
                  else
                    TextButton(
                      onPressed: _carregar,
                      child: const Text('Tentar novamente'),
                    ),
                ],
              )
            else if (cozinha == null || cozinha.isEmpty)
              const Text(
                'Sua conta não possui uma cozinha vinculada. Solicite a vinculação ao administrador.',
                style: TextStyle(color: _muted),
              )
            else if (filtrados != null && filtrados.isEmpty)
              Text(
                modelos!.isEmpty
                    ? 'Nenhum modelo encontrado para sua cozinha.'
                    : 'Nenhum modelo corresponde à busca ou ao filtro.',
                style: const TextStyle(color: _muted),
              )
            else if (filtrados != null)
              for (final modelo in filtrados)
                _ModeloCard(
                  modelo: modelo,
                  onTap: () => _abrirPreview(modelo),
                  onPrint: () => _abrirPreview(modelo, iniciarEdicao: true),
                ),
          ],
        ),
      ),
    );
  }
}

class _ModeloCard extends StatelessWidget {
  final ModeloEtiqueta modelo;
  final VoidCallback? onTap;
  final VoidCallback? onPrint;

  const _ModeloCard({required this.modelo, this.onTap, this.onPrint});

  String _medida(double valor) => valor == valor.roundToDouble()
      ? valor.toInt().toString()
      : valor.toString();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surface,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.label_outline, color: _muted, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    modelo.nome,
                    style: const TextStyle(
                      color: _text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${modelo.codigo} · ${_medida(modelo.larguraMm)} x ${_medida(modelo.alturaMm)} mm',
                    style: const TextStyle(color: _muted),
                  ),
                  if (modelo.padrao)
                    const Text('Padrão', style: TextStyle(color: _muted)),
                ],
              ),
            ),
            Text(
              modelo.ativo ? 'Ativo' : 'Inativo',
              style: TextStyle(
                color: modelo.ativo ? Colors.greenAccent : _muted,
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Editar e imprimir etiqueta',
              onPressed: modelo.ativo ? onPrint : null,
              icon: const Icon(Icons.print_outlined, color: _text),
            ),
          ],
        ),
      ),
    );
  }
}
