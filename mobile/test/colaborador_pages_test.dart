import 'dart:convert';

import 'package:ficha7_app/pages/colaborador/detalhe_trabalho_colaborador.dart';
import 'package:ficha7_app/pages/colaborador/historico_colaborador.dart';
import 'package:ficha7_app/pages/colaborador/notas_colaborador.dart';
import 'package:ficha7_app/pages/colaborador/perfil_colaborador.dart';
import 'package:ficha7_app/pages/route_names.dart';
import 'package:ficha7_app/pages/screens/home_colaborador.dart';
import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:ficha7_app/pages/services/colaborador_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
    AuthApi.currentSession = const AuthSession(
      accessToken: 'collaborator-token',
      refreshToken: 'refresh-token',
      user: AuthenticatedUser(
        id: 8,
        email: 'filipe@example.com',
        profile: 'colaborador',
        permissions: [],
        name: 'Filipe Martins',
      ),
    );
  });

  tearDown(() {
    AuthApi.currentSession = null;
  });

  testWidgets('opens a work detail from the collaborator list', (tester) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/notificacoes/':
          return http.Response(
            jsonEncode(<Object>[]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/':
          return http.Response(
            jsonEncode([_workJson()]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/':
          return http.Response(
            jsonEncode(_workJson(includeTeeth: true)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/execucao/':
          return http.Response(
            jsonEncode({
              'estado_trabalho': 'em_progresso',
              'etapa_atual': {
                'id': 5,
                'nome': 'Fresagem CAD/CAM',
                'ordem': 3,
                'estado': 'em_progresso',
                'ativa': true,
                'responsavel_id': 8,
                'responsavel': 'Filipe Martins',
              },
              'etapas': [
                {
                  'id': 5,
                  'nome': 'Fresagem CAD/CAM',
                  'ordem': 3,
                  'estado': 'em_progresso',
                  'ativa': true,
                  'responsavel_id': 8,
                  'responsavel': 'Filipe Martins',
                },
              ],
              'etapas_modelo_disponiveis': [],
              'historico': [],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        default:
          fail('Pedido inesperado: ${request.method} ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeColaboradorPage(colaboradorApi: api),
        routes: {
          AppRouteNames.collaboratorPath: (_) =>
              HomeColaboradorPage(colaboradorApi: api),
          AppRouteNames.collaboratorWorkDetailPath: (_) =>
              DetalheTrabalhoColaboradorPage(
                trabalhoId: 27,
                colaboradorApi: api,
              ),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Todos os trabalhos'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    await tester.tap(find.text('Em execução'));
    await tester.pumpAndSettle();
    expect(find.text('Todos os trabalhos'), findsNothing);
    expect(find.text('Em execução'), findsNWidgets(2));
    await tester.tap(find.text('Ana Silva'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe do trabalho'), findsOneWidget);
    expect(find.text('Dados do trabalho'), findsOneWidget);
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      0,
    );
    await tester.tap(
      find
          .descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text('Trabalhos'),
          )
          .last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Todos os trabalhos'), findsOneWidget);
  });

  testWidgets('opens collaborator history from the work dashboard', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/notificacoes/':
          return http.Response(
            jsonEncode(<Object>[]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/':
          return http.Response(
            jsonEncode([_workJson()]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/realizados/':
          return http.Response(
            jsonEncode([
              {
                ..._workJson(),
                'estado': 'Concluído',
                'data_finalizacao': '2026-12-15',
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/execucao/':
          return http.Response(
            jsonEncode({
              'estado_trabalho': 'concluido',
              'etapa_atual': null,
              'etapas': [],
              'etapas_modelo_disponiveis': [],
              'historico': [],
              'notas': [],
              'atividade': [
                {
                  'id': 'auditoria-7',
                  'tipo': 'etapa_trabalho',
                  'titulo': 'Etapa assumida',
                  'detalhe': 'Por Iniciar → Em Processamento',
                  'autor': 'Filipe Martins',
                  'data_hora': '2026-12-15T09:30:00Z',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        default:
          fail('Pedido inesperado: ${request.method} ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeColaboradorPage(colaboradorApi: api),
        routes: {
          AppRouteNames.collaboratorHistoryPath: (_) =>
              HistoricoColaboradorPage(colaboradorApi: api),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Histórico'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      1,
    );
    expect(find.text('Histórico de atividade'), findsOneWidget);
    expect(find.text('Etapa assumida'), findsOneWidget);
    expect(find.text('#27 · Ana Silva'), findsAtLeastNWidgets(1));
    expect(find.text('Concluído a 15/12/2026'), findsOneWidget);
  });

  testWidgets('opens collaborator notes from the work dashboard', (
    tester,
  ) async {
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/notificacoes/':
          return http.Response(
            jsonEncode(<Object>[]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/':
          return http.Response(
            jsonEncode([_workJson()]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/realizados/':
          return http.Response(
            jsonEncode(<Object>[]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/execucao/':
          return http.Response(
            jsonEncode({
              'estado_trabalho': 'em_progresso',
              'etapa_atual': null,
              'etapas': [],
              'etapas_modelo_disponiveis': [],
              'historico': [],
              'atividade': [],
              'notas': [
                {
                  'id': 12,
                  'conteudo': 'Confirmar a cor antes da fresagem.',
                  'autor': 'filipe@example.com',
                  'visivel_cliente': false,
                  'criada_em': '2026-12-15T10:00:00Z',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        default:
          fail('Pedido inesperado: ${request.method} ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeColaboradorPage(colaboradorApi: api),
        routes: {
          AppRouteNames.collaboratorNotesPath: (_) =>
              NotasColaboradorPage(colaboradorApi: api),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Notas'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      2,
    );
    expect(find.text('Notas dos trabalhos'), findsOneWidget);
    expect(find.text('Confirmar a cor antes da fresagem.'), findsOneWidget);
    expect(find.text('INTERNA'), findsOneWidget);
  });

  testWidgets('opens the collaborator profile with active permissions', (
    tester,
  ) async {
    AuthApi.currentSession = const AuthSession(
      accessToken: 'collaborator-token',
      refreshToken: 'refresh-token',
      user: AuthenticatedUser(
        id: 8,
        email: 'filipe@example.com',
        profile: 'colaborador',
        permissions: ['criar_trabalhos', 'historico_equipa'],
        name: 'Filipe Martins',
      ),
    );
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/notificacoes/') {
        return http.Response(
          jsonEncode(<Object>[]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      expect(request.url.path, '/api/v1/trabalhos/');
      return http.Response(
        jsonEncode(<Object>[]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeColaboradorPage(colaboradorApi: api),
        routes: {
          AppRouteNames.collaboratorProfilePath: (_) =>
              const PerfilColaboradorPage(),
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Perfil'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Logótipo do laboratório'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      4,
    );
    expect(find.text('Perfil'), findsNWidgets(2));
    expect(find.text('Filipe Martins'), findsNWidgets(2));
    expect(find.text('filipe@example.com'), findsOneWidget);
    expect(find.text('Consultar e criar trabalhos'), findsOneWidget);
    expect(find.text('Consultar o histórico de toda a equipa'), findsOneWidget);
  });

  testWidgets('requires a reason before placing an assigned stage on hold', (
    tester,
  ) async {
    Map<String, dynamic>? submittedAction;
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        submittedAction = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'detail': 'Etapa colocada em standby.'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      switch (request.url.path) {
        case '/api/v1/trabalhos/27/':
          return http.Response(
            jsonEncode(_workJson(includeTeeth: true)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/execucao/':
          return http.Response(
            jsonEncode({
              'estado_trabalho': 'em_progresso',
              'etapa_atual': _activeStage(),
              'etapas': [_activeStage()],
              'etapas_modelo_disponiveis': [],
              'historico': [],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        default:
          fail('Pedido inesperado: ${request.method} ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DetalheTrabalhoColaboradorPage(
          trabalhoId: 27,
          colaboradorApi: api,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Colocar em espera'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'A aguardar material');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(submittedAction, {
      'acao': 'standby',
      'etapa_id': 5,
      'justificacao': 'A aguardar material',
    });
  });

  testWidgets('creates a new internal work note', (tester) async {
    Map<String, dynamic>? submittedNote;
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/trabalhos/27/execucao/');
        submittedNote = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 14,
            'conteudo': 'A aguardar autorização.',
            'autor': 'filipe@example.com',
            'visivel_cliente': false,
            'criada_em': '2026-12-16T10:00:00Z',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      switch (request.url.path) {
        case '/api/v1/trabalhos/27/':
          return http.Response(
            jsonEncode(_workJson(includeTeeth: true)),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        case '/api/v1/trabalhos/27/execucao/':
          return http.Response(
            jsonEncode({
              'estado_trabalho': 'em_progresso',
              'etapa_atual': _activeStage(),
              'etapas': [_activeStage()],
              'etapas_modelo_disponiveis': [],
              'historico': [],
              'notas': [],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        default:
          fail('Pedido inesperado: ${request.method} ${request.url}');
      }
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DetalheTrabalhoColaboradorPage(
          trabalhoId: 27,
          colaboradorApi: api,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(find.text('Notas do trabalho'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.enterText(find.byType(TextField), 'A aguardar autorização.');
    await tester.pump();
    await tester.tap(find.text('Guardar nota'));
    await tester.pumpAndSettle();

    expect(submittedNote, {
      'conteudo': 'A aguardar autorização.',
      'visivel_cliente': false,
    });
    expect(find.text('A aguardar autorização.'), findsOneWidget);
    expect(find.text('Nota guardada.'), findsOneWidget);
  });
}

Map<String, dynamic> _workJson({bool includeTeeth = false}) => {
  'id': 27,
  'cliente_nome': 'Clínica Exemplo',
  'paciente_nome': 'Ana Silva',
  'tipo_trabalho_nome': 'Coroa',
  'natureza': 'Digital',
  'cor': 'A2',
  'observacoes': '',
  'materiais': ['Dissilicato'],
  if (includeTeeth) 'dentes': [11, 21],
  'estado': 'Em Processamento',
  'data_limite': '2026-12-20',
  'data_proxima_consulta': '2026-12-22',
  'data_finalizacao': null,
};

Map<String, dynamic> _activeStage() => {
  'id': 5,
  'nome': 'Fresagem CAD/CAM',
  'ordem': 3,
  'estado': 'em_progresso',
  'ativa': true,
  'responsavel_id': 8,
  'responsavel': 'Filipe Martins',
};
