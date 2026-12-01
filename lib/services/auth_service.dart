import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/empresa.dart';
import '../models/sessao.dart';
import '../models/usuario.dart';

class AuthException implements Exception {
  final String message;
  final String? code;

  const AuthException(this.message, {this.code});

  @override
  String toString() => message;
}

class LoginResult {
  final Sessao? sessao;
  final String? userId;

  const LoginResult.sessao(Sessao value) : sessao = value, userId = null;
  const LoginResult.doisFatores(String value) : userId = value, sessao = null;
}

class AuthService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://iaetiqueta.com.br/api/v1',
  );
  static const _timeout = Duration(seconds: 15);

  final http.Client _client;
  final String _baseUrl;

  AuthService({http.Client? client, String? apiBaseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = (apiBaseUrl ?? baseUrl).replaceAll(RegExp(r'/+$'), '');

  void dispose() => _client.close();

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    late final http.Response response;
    try {
      final uri = Uri.parse('$_baseUrl$path');
      final headers = <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      response =
          await (body == null
                  ? _client.get(uri, headers: headers)
                  : _client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(_timeout);
    } on TimeoutException {
      throw const AuthException('Tempo de conexão esgotado. Tente novamente.');
    } on http.ClientException {
      throw const AuthException(
        'Não foi possível conectar ao serviço de autenticação. Verifique sua conexão.',
      );
    }

    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } on FormatException {
      // Respostas de erro do proxy podem não ser JSON.
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = data?['erro'] ?? data?['message'];
      final message = error is String && error.isNotEmpty
          ? error
          : response.statusCode >= 500
          ? 'Serviço de autenticação indisponível (HTTP ${response.statusCode}).'
          : 'Não foi possível autenticar (HTTP ${response.statusCode}).';
      throw AuthException(
        message,
        code: data?['codigo'] is String ? data!['codigo'] as String : null,
      );
    }
    if (data == null) {
      throw const AuthException('Resposta inválida do servidor.');
    }
    return data;
  }

  Future<LoginResult> login({
    required String email,
    required String senha,
  }) async {
    final data = await _request(
      '/auth/login',
      body: {'email': email.trim(), 'password': senha, 'origem': 'app'},
    );
    if (data['precisa_2fa'] == true) {
      final userId = data['user_id'];
      if (userId is! String || userId.isEmpty) {
        throw const AuthException(
          'Resposta inválida do servidor: usuário ausente.',
        );
      }
      return LoginResult.doisFatores(userId);
    }
    return LoginResult.sessao(await _sessao(data));
  }

  Future<Sessao> validar2FA(String userId, String codigo) async {
    final data = await _request(
      '/auth/2fa/validar',
      body: {'user_id': userId, 'codigo': codigo},
    );
    // O usuário retornado pela validação não inclui os dados da empresa.
    return _sessao(data, carregarUsuario: true);
  }

  Future<void> reenviar2FA(String userId) async {
    await _request('/auth/2fa/enviar', body: {'user_id': userId});
  }

  Future<void> reenviarVerificacao(String email) async {
    await _request(
      '/auth/reenviar-verificacao-publico',
      body: {'email': email.trim().toLowerCase()},
    );
  }

  Future<Sessao> _sessao(
    Map<String, dynamic> data, {
    bool carregarUsuario = false,
  }) async {
    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw const AuthException(
        'Resposta inválida do servidor: token ausente.',
      );
    }
    var user = data['usuario'];
    if (carregarUsuario || user == null) {
      user = await _request('/auth/me', token: token);
    }
    if (user is! Map<String, dynamic> ||
        user['id'] is! String ||
        (user['id'] as String).isEmpty ||
        user['nome'] is! String ||
        user['email'] is! String ||
        user['perfil'] is! String) {
      throw const AuthException(
        'Resposta inválida do servidor: usuário ausente.',
      );
    }
    return Sessao(
      token: token,
      usuario: Usuario.fromJson(user),
      empresa: Empresa.fromJson(user),
    );
  }
}
