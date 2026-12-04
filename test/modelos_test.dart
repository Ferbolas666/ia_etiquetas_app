import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ia_etiquetas_app/models/empresa.dart';
import 'package:ia_etiquetas_app/models/sessao.dart';
import 'package:ia_etiquetas_app/models/usuario.dart';
import 'package:ia_etiquetas_app/screens/templates/templates_tab.dart';
import 'package:ia_etiquetas_app/screens/main_shell.dart';
import 'package:ia_etiquetas_app/services/modelos_service.dart';

Sessao sessao([String? cozinha = 'cozinha-a']) => Sessao(
  token: 'token-teste',
  usuario: Usuario(
    id: '1',
    nome: 'Ana',
    email: 'ana@example.com',
    perfil: 'operador',
    cozinhaId: cozinha,
  ),
  empresa: Empresa(id: '1', nome: 'Empresa'),
);

Map<String, dynamic> modelo(String id, String? cozinha, {bool ativo = true}) =>
    {
      'id': id,
      'codigo': 'T$id',
      'nome': 'Modelo $id',
      'largura_mm': 75,
      'altura_mm': 50.5,
      'ativo': ativo,
      'padrao': false,
      'cozinha_id': cozinha,
    };

void main() {
  test('envia token e mantém somente modelos da cozinha da sessão', () async {
    final service = ModelosService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/modelos-etiqueta/minha-cozinha');
        expect(request.headers['Authorization'], 'Bearer token-teste');
        return http.Response(
          jsonEncode([
            modelo('1', 'cozinha-a'),
            modelo('2', 'cozinha-b'),
            modelo('3', null),
            modelo('4', 'cozinha-a', ativo: false),
          ]),
          200,
        );
      }),
    );
    addTearDown(service.dispose);
    final lista = await service.listar(sessao());
    expect(lista.map((m) => m.id), ['1', '4']);
    expect(lista.last.ativo, false);
  });

  test('sem cozinha não consulta a API nem apresenta modelos', () async {
    final service = ModelosService(
      client: MockClient((_) async => fail('não deveria consultar a API')),
    );
    addTearDown(service.dispose);
    expect(await service.listar(sessao(null)), isEmpty);
  });

  test('respostas inválidas e sessão expirada são erros explícitos', () async {
    final invalido = ModelosService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    final expirado = ModelosService(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    addTearDown(invalido.dispose);
    addTearDown(expirado.dispose);
    await expectLater(
      invalido.listar(sessao()),
      throwsA(
        isA<ModelosException>().having(
          (e) => e.mensagem,
          'mensagem',
          contains('inválida'),
        ),
      ),
    );
    await expectLater(
      expirado.listar(sessao()),
      throwsA(
        isA<ModelosException>().having(
          (e) => e.sessaoExpirada,
          'sessaoExpirada',
          true,
        ),
      ),
    );
  });

  testWidgets('lista, pesquisa, filtra e atualiza os modelos', (tester) async {
    var consultas = 0;
    final service = ModelosService(
      client: MockClient((_) async {
        consultas++;
        return http.Response(
          jsonEncode([
            modelo('1', 'cozinha-a'),
            modelo('2', 'cozinha-a', ativo: false),
            modelo('3', 'cozinha-b'),
          ]),
          200,
        );
      }),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplatesTab(sessao: sessao(), service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 modelos disponíveis'), findsOneWidget);
    expect(find.text('Modelo 1'), findsOneWidget);
    expect(find.text('Modelo 2'), findsOneWidget);
    expect(find.text('Modelo 3'), findsNothing);
    expect(find.text('T1 · 75 x 50.5 mm'), findsOneWidget);
    await tester.tap(find.text('Inativos'));
    await tester.pumpAndSettle();
    expect(find.text('Modelo 1'), findsNothing);
    expect(find.text('Modelo 2'), findsOneWidget);
    await tester.tap(find.text('Todos'));
    await tester.enterText(find.byType(TextField), 'T1');
    await tester.pumpAndSettle();
    expect(find.text('Modelo 1'), findsOneWidget);
    expect(find.text('Modelo 2'), findsNothing);
    await tester.tap(find.byTooltip('Atualizar modelos'));
    await tester.pumpAndSettle();
    expect(consultas, 2);
  });

  testWidgets('mostra erro e permite tentar novamente', (tester) async {
    var consultas = 0;
    final service = ModelosService(
      client: MockClient((_) async {
        consultas++;
        return consultas == 1
            ? http.Response('{}', 503)
            : http.Response(jsonEncode([modelo('1', 'cozinha-a')]), 200);
      }),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplatesTab(sessao: sessao(), service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 503'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Modelo 1'), findsOneWidget);
  });

  testWidgets('informa falta de cozinha vinculada', (tester) async {
    final service = ModelosService(
      client: MockClient((_) async => fail('não deveria consultar a API')),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplatesTab(sessao: sessao(null), service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('não possui uma cozinha vinculada'),
      findsOneWidget,
    );
  });

  testWidgets('informa sessão expirada e oferece voltar ao login', (
    tester,
  ) async {
    final service = ModelosService(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplatesTab(sessao: sessao(), service: service),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('sessão expirou'), findsOneWidget);
    expect(find.text('Voltar ao login'), findsOneWidget);
  });

  testWidgets('aba do aplicativo carrega e atualiza contador no início', (
    tester,
  ) async {
    var consultas = 0;
    final service = ModelosService(
      client: MockClient((_) async {
        consultas++;
        return http.Response(jsonEncode([modelo('1', 'cozinha-a')]), 200);
      }),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(sessao: sessao(), modelosService: service),
      ),
    );
    await tester.pumpAndSettle();
    expect(consultas, 0);
    await tester.tap(find.text('Modelos').last);
    await tester.pumpAndSettle();
    expect(consultas, 1);
    expect(find.text('Modelo 1'), findsOneWidget);
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });
}
