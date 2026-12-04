import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ia_etiquetas_app/models/empresa.dart';
import 'package:ia_etiquetas_app/models/modelo_etiqueta.dart';
import 'package:ia_etiquetas_app/models/sessao.dart';
import 'package:ia_etiquetas_app/models/usuario.dart';
import 'package:ia_etiquetas_app/screens/templates/templates_tab.dart';
import 'package:ia_etiquetas_app/screens/main_shell.dart';
import 'package:ia_etiquetas_app/services/impressao_service.dart';
import 'package:ia_etiquetas_app/services/modelos_service.dart';
import 'package:ia_etiquetas_app/services/zpl_etiqueta.dart';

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
  test('mantém layout e impressora vinculada ao modelo', () {
    final data = modelo('1', 'cozinha-a')
      ..['impressora_id'] = 'impressora-1'
      ..['linguagem'] = 'ZPL'
      ..['dpi'] = 203
      ..['layout_json'] = {
        'elementos': [
          {'type': 'text', 'text': 'Produto'},
        ],
      };

    final parsed = ModeloEtiqueta.fromJson(data);
    expect(parsed.impressoraId, 'impressora-1');
    expect(parsed.linguagem, 'ZPL');
    expect(parsed.dpi, 203);
    expect(parsed.layoutJson?['elementos'], hasLength(1));
  });

  test('gera ZPL com os valores editados no layout do modelo', () {
    final modelo = ModeloEtiqueta(
      id: '1',
      codigo: 'T001',
      nome: 'Etiqueta de teste',
      larguraMm: 75,
      alturaMm: 50,
      ativo: true,
      padrao: false,
      cozinhaId: 'cozinha-a',
      impressoraId: 'impressora-1',
      linguagem: 'ZPL',
      dpi: 203,
      layoutJson: {
        'cortes_mm': {'left': 0, 'right': 0, 'top': 0, 'bottom': 0},
        'elementos': [
          {
            'type': 'text',
            'x': 4,
            'y': 4,
            'w': 92,
            'h': 12,
            'text': 'Produto',
            'size': 5.5,
            'bold': true,
            'align': 'center',
          },
          {'type': 'line', 'x': 4, 'y': 17, 'w': 92, 'h': 2},
          {
            'type': 'custom',
            'x': 8,
            'y': 22,
            'w': 84,
            'h': 9,
            'label': 'Lote',
            'text': 'Original',
            'size': 3.5,
          },
        ],
      },
    );

    final campos = camposEditaveisModelo(modelo);
    expect(campos.map((campo) => campo.chave), ['texto_1', 'custom_3']);
    final zpl = gerarZpl(modelo, {
      'texto_1': 'Suco de açaí',
      'custom_3': 'L42',
    });
    expect(zpl, startsWith('^XA'));
    expect(zpl, contains('Suco de acai'));
    expect(zpl, contains('Lote: L42'));
    expect(zpl, endsWith('^XZ'));
  });

  test('gera prévia com os valores editados usando a rota do React', () async {
    final service = ModelosService(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/modelos-etiqueta/1/preview-png');
        expect(request.headers['Authorization'], 'Bearer token-teste');
        expect(jsonDecode(request.body), {
          'valores': {'texto_1': 'Suco de açaí'},
        });
        return http.Response.bytes([1, 2, 3], 200);
      }),
    );
    addTearDown(service.dispose);

    expect(
      await service.previewPNG(
        sessao(),
        '1',
        valores: {'texto_1': 'Suco de açaí'},
      ),
      [1, 2, 3],
    );
  });

  test('envia ZPL autenticado ao agente da impressora vinculada', () async {
    final service = ImpressaoService(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/api/v1/impressoras/impressora-1/imprimir-agente',
        );
        expect(request.headers['Authorization'], 'Bearer token-teste');
        expect(jsonDecode(request.body), {'zpl': '^XA^XZ'});
        return http.Response(
          jsonEncode({'sucesso': true, 'mensagem': 'Etiqueta enviada.'}),
          200,
        );
      }),
    );
    addTearDown(service.dispose);

    expect(
      await service.imprimir(
        sessao: sessao(),
        impressoraId: 'impressora-1',
        zpl: '^XA^XZ',
      ),
      'Etiqueta enviada.',
    );
  });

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
