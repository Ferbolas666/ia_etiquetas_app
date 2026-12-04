import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/modelo_etiqueta.dart';
import '../models/sessao.dart';
import 'auth_service.dart';

class ModelosException implements Exception {
  final String mensagem;
  final bool sessaoExpirada;
  const ModelosException(this.mensagem, {this.sessaoExpirada = false});
}

class ModelosService {
  final http.Client _client;
  final String _baseUrl;

  ModelosService({http.Client? client, String? apiBaseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (apiBaseUrl ?? AuthService.baseUrl).replaceAll(
        RegExp(r'/+$'),
        '',
      );

  void dispose() => _client.close();

  Future<List<ModeloEtiqueta>> listar(Sessao sessao) async {
    // ⚠️ TESTE: early return removido para sempre bater na API.
    // final cozinhaId = sessao.usuario.cozinhaId;
    // if (cozinhaId == null || cozinhaId.isEmpty) return [];

    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$_baseUrl/modelos-etiqueta/minha-cozinha'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer ${sessao.token}',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ModelosException(
        'Tempo de conexão esgotado. Tente novamente.',
      );
    } on http.ClientException {
      throw const ModelosException(
        'Não foi possível conectar. Verifique sua internet.',
      );
    }

    // ⚠️ TESTE: deixa visível o que veio do backend.
    // ignore: avoid_print
    print('URL: $_baseUrl/modelos-etiqueta/minha-cozinha');
    // ignore: avoid_print
    print('status: ${response.statusCode}');
    // ignore: avoid_print
    print('body: ${response.body}');

    if (response.statusCode == 401) {
      throw const ModelosException(
        'Sua sessão expirou. Entre novamente.',
        sessaoExpirada: true,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ModelosException(
        'Não foi possível carregar os modelos (HTTP ${response.statusCode}).',
      );
    }
    try {
      final data = jsonDecode(response.body);
      if (data is! List) throw const FormatException();

      // ⚠️ TESTE: .where((modelo) => modelo.cozinhaId == cozinhaId) removido.
      return data
          .map((item) {
            if (item is! Map<String, dynamic>) throw const FormatException();
            return ModeloEtiqueta.fromJson(item);
          })
          .toList();
    } on FormatException {
      throw const ModelosException(
        'O servidor retornou uma lista de modelos inválida.',
      );
    }
  }
}