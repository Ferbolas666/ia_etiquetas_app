import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/modelo_etiqueta.dart';
import '../models/sessao.dart';
import 'auth_service.dart';

class ModelosException implements Exception {
  final String mensagem;
  final bool sessaoExpirada;
  const ModelosException(this.mensagem, {this.sessaoExpirada = false});

  @override
  String toString() => mensagem;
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
      return data.map((item) {
        if (item is! Map<String, dynamic>) throw const FormatException();
        return ModeloEtiqueta.fromJson(item);
      }).toList();
    } on FormatException {
      throw const ModelosException(
        'O servidor retornou uma lista de modelos inválida.',
      );
    }
  }

  Future<Uint8List> previewPNG(
    Sessao sessao,
    String modeloId, {
    Map<String, String> valores = const {},
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$_baseUrl/modelos-etiqueta/$modeloId/preview-png'),
            headers: {
              'Accept': 'image/png',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sessao.token}',
            },
            body: jsonEncode({'valores': valores}),
          )
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const ModelosException(
        'Tempo de conexão esgotado ao gerar o preview.',
      );
    } on http.ClientException {
      throw const ModelosException(
        'Não foi possível conectar. Verifique sua internet.',
      );
    }

    if (response.statusCode == 401) {
      throw const ModelosException(
        'Sua sessão expirou. Entre novamente.',
        sessaoExpirada: true,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var msg =
          'Não foi possível gerar o preview (HTTP ${response.statusCode}).';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['erro'] is String) {
          msg = data['erro'] as String;
        }
      } catch (_) {}
      throw ModelosException(msg);
    }

    return response.bodyBytes;
  }
}
