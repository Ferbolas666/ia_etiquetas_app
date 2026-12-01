import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ia_etiquetas_app/services/auth_service.dart';

void main() {
  test('login envia credenciais e origem do app e cria sessão', () async {
    final auth = AuthService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/login');
        expect(jsonDecode(request.body), {
          'email': 'ana@example.com',
          'password': 'senha',
          'origem': 'app',
        });
        return http.Response(
          '{"token":"abc","usuario":{"id":"123","nome":"Ana",'
          '"email":"ana@example.com","perfil":"admin",'
          '"empresa_id":"e1","empresa_nome":"Empresa Real"}}',
          200,
        );
      }),
    );
    addTearDown(auth.dispose);
    final result = await auth.login(email: ' ana@example.com ', senha: 'senha');
    expect(result.sessao?.token, 'abc');
    expect(result.sessao?.empresa.nome, 'Empresa Real');
    expect(result.userId, isNull);
  });

  test('validação 2FA carrega usuário completo usando o token', () async {
    final auth = AuthService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/validar')) {
          expect(jsonDecode(request.body), {
            'user_id': '123',
            'codigo': '123456',
          });
          return http.Response('{"token":"abc","usuario":{"id":"123"}}', 200);
        }
        expect(request.url.path, '/api/v1/auth/me');
        expect(request.headers['Authorization'], 'Bearer abc');
        return http.Response(
          '{"id":"123","nome":"Ana","email":"ana@example.com",'
          '"perfil":"admin","empresa_nome":"Empresa Real"}',
          200,
        );
      }),
    );
    addTearDown(auth.dispose);
    final sessao = await auth.validar2FA('123', '123456');
    expect(sessao.empresa.nome, 'Empresa Real');
  });

  test('preserva mensagem e código retornados pelo backend', () async {
    final auth = AuthService(
      client: MockClient(
        (_) async => http.Response(
          '{"erro":"Confirme seu e-mail antes de entrar.",'
          '"codigo":"email_nao_verificado"}',
          403,
        ),
      ),
    );
    addTearDown(auth.dispose);
    await expectLater(
      auth.login(email: 'ana@example.com', senha: 'senha'),
      throwsA(
        isA<AuthException>()
            .having((e) => e.code, 'code', 'email_nao_verificado')
            .having(
              (e) => e.message,
              'message',
              'Confirme seu e-mail antes de entrar.',
            ),
      ),
    );
  });

  test('respostas inválidas e falhas de conexão são explícitas', () async {
    final invalid = AuthService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    final offline = AuthService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    addTearDown(invalid.dispose);
    addTearDown(offline.dispose);
    await expectLater(
      invalid.login(email: 'a', senha: 'b'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      offline.login(email: 'a', senha: 'b'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          contains('conectar'),
        ),
      ),
    );
  });

  test('reenviar 2FA envia user_id e mostra erro do servidor', () async {
    final auth = AuthService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/2fa/enviar');
        expect(jsonDecode(request.body), {'user_id': '123'});
        return http.Response('{"erro":"aguarde 60s"}', 429);
      }),
    );
    addTearDown(auth.dispose);
    await expectLater(
      auth.reenviar2FA('123'),
      throwsA(
        isA<AuthException>().having((e) => e.message, 'message', 'aguarde 60s'),
      ),
    );
  });
}
