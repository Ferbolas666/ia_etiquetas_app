import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ia_etiquetas_app/screens/login/login_screen.dart';
import 'package:ia_etiquetas_app/services/auth_service.dart';

void main() {
  testWidgets('login sem duas etapas abre a sessão', (tester) async {
    final auth = AuthService(
      client: MockClient(
        (_) async => http.Response(
          '{"token":"abc","usuario":{"id":"123","nome":"Ana",'
          '"email":"ana@example.com","perfil":"admin"}}',
          200,
        ),
      ),
    );
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: auth)));
    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);
  });

  testWidgets('login com duas etapas abre a sessão', (tester) async {
    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add(request.url.path);
      switch (request.url.path) {
        case '/api/v1/auth/login':
          return http.Response('{"precisa_2fa":true,"user_id":"123"}', 200);
        case '/api/v1/auth/2fa/validar':
          expect(jsonDecode(request.body)['codigo'], '123456');
          return http.Response('{"token":"abc"}', 200);
        case '/api/v1/auth/me':
          return http.Response(
            '{"id":"123","nome":"Ana","email":"ana@example.com",'
            '"perfil":"admin","empresa_nome":"Empresa Real"}',
            200,
          );
        default:
          fail('Rota inesperada: ${request.url.path}');
      }
    });
    final auth = AuthService(client: client);
    addTearDown(auth.dispose);

    await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: auth)));
    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Verificação em duas etapas'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verificar e entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('Empresa Real'), findsWidgets);
    expect(requests, [
      '/api/v1/auth/login',
      '/api/v1/auth/2fa/validar',
      '/api/v1/auth/me',
    ]);
  });

  testWidgets('oferece reenvio quando e-mail não foi confirmado', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
          '{"codigo":"email_nao_verificado","erro":"Confirme seu e-mail antes de entrar."}',
          403,
        );
      }
      expect(request.url.path, '/api/v1/auth/reenviar-verificacao-publico');
      expect(jsonDecode(request.body)['email'], 'ana@example.com');
      return http.Response('{"status":"solicitado"}', 202);
    });
    final auth = AuthService(client: client);
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: auth)));
    await tester.enterText(find.byType(TextFormField).at(0), 'ANA@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Confirme seu e-mail antes de entrar.'), findsOneWidget);
    await tester.tap(find.text('Reenviar e-mail de confirmação'));
    await tester.pumpAndSettle();
    expect(find.textContaining('um novo link será enviado'), findsOneWidget);
  });

  testWidgets('mostra erro do código e permite reenviar após 60 segundos', (
    tester,
  ) async {
    final auth = AuthService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/v1/auth/login':
            return http.Response('{"precisa_2fa":true,"user_id":"123"}', 200);
          case '/api/v1/auth/2fa/validar':
            return http.Response('{"erro":"código inválido"}', 401);
          case '/api/v1/auth/2fa/enviar':
            return http.Response('{"status":"enviado"}', 202);
          default:
            fail('Rota inesperada: ${request.url.path}');
        }
      }),
    );
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp(home: LoginScreen(authService: auth)));
    await tester.enterText(find.byType(TextFormField).at(0), 'ana@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'senha');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verificar e entrar'));
    await tester.pumpAndSettle();
    expect(find.text('código inválido'), findsOneWidget);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Reenviar código'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Novo código enviado.'), findsOneWidget);
    expect(find.textContaining('Reenviar código em'), findsOneWidget);
  });
}
