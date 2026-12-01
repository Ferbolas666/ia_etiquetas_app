import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/auth_service.dart';
import '../main_shell.dart';

class TwoFactorScreen extends StatefulWidget {
  final AuthService authService;
  final String userId;
  final String email;

  const TwoFactorScreen({
    super.key,
    required this.authService,
    required this.userId,
    required this.email,
  });

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _codigo = TextEditingController();
  Timer? _timer;
  int _segundos = 60;
  bool _carregando = false;
  String? _mensagem;

  @override
  void initState() {
    super.initState();
    _iniciarContagem();
  }

  void _iniciarContagem() {
    _timer?.cancel();
    _segundos = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _segundos--);
      if (_segundos == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _verificar() async {
    if (_carregando) return;
    if (_codigo.text.length != 6) {
      setState(() => _mensagem = 'Digite os 6 dígitos do código.');
      return;
    }
    setState(() {
      _carregando = true;
      _mensagem = null;
    });
    try {
      final sessao = await widget.authService.validar2FA(
        widget.userId,
        _codigo.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => MainShell(sessao: sessao)),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _mensagem = e.message);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _reenviar() async {
    if (_carregando || _segundos > 0) return;
    setState(() {
      _carregando = true;
      _mensagem = null;
    });
    try {
      await widget.authService.reenviar2FA(widget.userId);
      if (!mounted) return;
      setState(() {
        _codigo.clear();
        _mensagem = 'Novo código enviado.';
        _iniciarContagem();
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _mensagem = e.message);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_carregando,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E17),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0A0E17),
          foregroundColor: Colors.white,
          title: const Text('Verificação em duas etapas'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Enviamos um código de 6 dígitos para ${widget.email}.',
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _codigo,
                  enabled: !_carregando,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Código de verificação',
                    labelStyle: TextStyle(color: Colors.white70),
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _verificar(),
                ),
                if (_mensagem != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _mensagem!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _carregando ? null : _verificar,
                  child: Text(
                    _carregando ? 'Aguarde...' : 'Verificar e entrar',
                  ),
                ),
                TextButton(
                  onPressed: _carregando || _segundos > 0 ? null : _reenviar,
                  child: Text(
                    _segundos > 0
                        ? 'Reenviar código em ${_segundos}s'
                        : 'Reenviar código',
                  ),
                ),
                TextButton(
                  onPressed: _carregando ? null : () => Navigator.pop(context),
                  child: const Text('Voltar ao login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
