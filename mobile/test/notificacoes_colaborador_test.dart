import 'dart:async';
import 'dart:convert';

import 'package:ficha7_app/pages/colaborador/notificacoes_colaborador.dart';
import 'package:ficha7_app/pages/route_names.dart';
import 'package:ficha7_app/pages/screens/home_colaborador.dart';
import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:ficha7_app/pages/services/colaborador_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('shows a loading state while notifications are being fetched', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    final client = MockClient((request) => response.future);
    addTearDown(client.close);
    final api = _api(client);

    await tester.pumpWidget(
      MaterialApp(home: NotificacoesColaboradorPage(colaboradorApi: api)),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    response.complete(_jsonResponse(<Object>[]));
    await tester.pumpAndSettle();
    expect(find.text('Sem notificações'), findsOneWidget);
  });

  testWidgets('shows an empty state for an empty notification list', (
    tester,
  ) async {
    final client = MockClient((request) async => _jsonResponse(<Object>[]));
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: NotificacoesColaboradorPage(colaboradorApi: _api(client)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sem notificações'), findsOneWidget);
    expect(
      find.text('As atualizações dos trabalhos e etapas aparecem aqui.'),
      findsOneWidget,
    );
  });

  testWidgets('shows authentication errors and allows retry', (tester) async {
    var fail = true;
    final client = MockClient((request) async {
      if (fail) {
        return _jsonResponse({'detail': 'Sessão inválida.'}, statusCode: 401);
      }
      return _jsonResponse(<Object>[]);
    });
    addTearDown(client.close);
    final api = _api(client);

    await tester.pumpWidget(
      MaterialApp(home: NotificacoesColaboradorPage(colaboradorApi: api)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'A sessão expirou. Inicia sessão novamente para consultar as notificações.',
      ),
      findsOneWidget,
    );

    fail = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Sem notificações'), findsOneWidget);
  });

  testWidgets('marks a notification read only after the server confirms it', (
    tester,
  ) async {
    final requests = <String>[];
    final client = MockClient((request) async {
      requests.add('${request.method} ${request.url.path}');
      if (request.method == 'GET') {
        return _jsonResponse([_notificationJson()]);
      }
      return _jsonResponse({'id': 42, 'lida_em': '2026-12-15T12:30:00Z'});
    });
    addTearDown(client.close);
    final api = _api(client);

    await tester.pumpWidget(
      MaterialApp(home: NotificacoesColaboradorPage(colaboradorApi: api)),
    );
    await tester.pumpAndSettle();
    expect(api.notificacoesPorLer.value, 1);
    expect(find.text('Etapa disponível: Polimento'), findsOneWidget);
    expect(find.text('Trabalho #27'), findsOneWidget);
    expect(find.text('Nova etapa disponível.'), findsOneWidget);

    await tester.tap(find.text('Marcar como lida'));
    await tester.pumpAndSettle();

    expect(requests, [
      'GET /api/v1/notificacoes/',
      'POST /api/v1/notificacoes/42/ler/',
    ]);
    expect(api.notificacoesPorLer.value, 0);
    expect(find.text('Lida'), findsOneWidget);
    expect(find.text('Marcar como lida'), findsNothing);
  });

  testWidgets('opens collaborator notifications from the bottom navigation', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/trabalhos/') {
        return _jsonResponse(<Object>[]);
      }
      if (request.url.path == '/api/v1/notificacoes/') {
        return _jsonResponse([_notificationJson()]);
      }
      fail('Pedido inesperado: ${request.method} ${request.url}');
    });
    addTearDown(client.close);
    final api = _api(client);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeColaboradorPage(colaboradorApi: api),
        routes: {
          AppRouteNames.collaboratorNotificationsPath: (_) =>
              NotificacoesColaboradorPage(colaboradorApi: api),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(api.notificacoesPorLer.value, 1);
    await tester.tap(
      find
          .descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text('Notificações'),
          )
          .last,
    );
    await tester.pumpAndSettle();

    expect(find.text('Etapa disponível: Polimento'), findsOneWidget);
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      3,
    );
  });
}

ColaboradorApi _api(http.Client client) => ColaboradorApi(
  client: client,
  baseUri: Uri.parse('https://api.example.test/api/v1/'),
);

http.Response _jsonResponse(Object body, {int statusCode = 200}) =>
    http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Map<String, dynamic> _notificationJson() => {
  'id': 42,
  'tipo': 'etapa_disponivel',
  'titulo': 'Etapa disponível: Polimento',
  'conteudo': 'Nova etapa disponível.',
  'trabalho': 27,
  'criada_em': '2026-12-15T10:00:00Z',
  'lida_em': null,
};
