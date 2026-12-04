import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sessao.dart';
import 'auth_service.dart';

class ImpressaoException implements Exception {
  final String mensagem;
  final bool sessaoExpirada;

  const ImpressaoException(this.mensagem, {this.sessaoExpirada = false});

  @override
  String toString() => mensagem;
}

class ImpressaoService {
  final http.Client _client;
  final String _baseUrl;

  ImpressaoService({http.Client? client, String? apiBaseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (apiBaseUrl ?? AuthService.baseUrl).replaceAll(
        RegExp(r'/+$'),
        '',
      );

  void dispose() => _client.close();

  Future<String> imprimir({
    required Sessao sessao,
    required String impressoraId,
    required String zpl,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(
              '$_baseUrl/impressoras/${Uri.encodeComponent(impressoraId)}/imprimir-agente',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sessao.token}',
            },
            body: jsonEncode({'zpl': zpl}),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ImpressaoException(
        'Tempo de conexão esgotado ao enviar a etiqueta.',
      );
    } on http.ClientException {
      throw const ImpressaoException(
        'Não foi possível conectar ao agente de impressão.',
      );
    }

    if (response.statusCode == 401) {
      throw const ImpressaoException(
        'Sua sessão expirou. Entre novamente.',
        sessaoExpirada: true,
      );
    }

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      data = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map && data['mensagem'] is String
          ? data['mensagem'] as String
          : data is Map && data['erro'] is String
          ? data['erro'] as String
          : 'Não foi possível imprimir (HTTP ${response.statusCode}).';
      throw ImpressaoException(message);
    }

    if (data is! Map || data['sucesso'] is! bool) {
      throw const ImpressaoException(
        'O agente retornou uma resposta de impressão inválida.',
      );
    }
    final message = data['mensagem'] is String
        ? data['mensagem'] as String
        : 'Etiqueta enviada ao agente de impressão.';
    if (data['sucesso'] != true) throw ImpressaoException(message);
    return message;
  }
}
