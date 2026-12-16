// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ficha7_app/main.dart';
import 'package:ficha7_app/pages/app_route.dart';
import 'package:ficha7_app/pages/route_names.dart';
import 'package:ficha7_app/pages/cliente/detalhe_pedido.dart';
import 'package:ficha7_app/pages/cliente/novo_pedido.dart';
import 'package:ficha7_app/pages/cliente/pagina_principal.dart';
import 'package:ficha7_app/pages/screens/criartrabalho.dart';
import 'package:ficha7_app/pages/screens/home_colaborador.dart';
import 'package:ficha7_app/pages/screens/home_admin.dart';
import 'package:ficha7_app/pages/screens/login_screen.dart';
import 'package:ficha7_app/pages/screens/trabalhos_admin.dart';
import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:ficha7_app/pages/services/cliente_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Shows the institutional landing page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('RECEÇÃO DIGITAL'), findsOneWidget);
  });

  testWidgets('Client new-order page keeps navigation and accepts free text', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/cliente/catalogo/');
      return http.Response(
        jsonEncode({
          'tipos_trabalho': [
            {'id': 5, 'nome': 'Coroa'},
          ],
          'materiais': <Map<String, dynamic>>[],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: NovoPedidoPage(
          clienteApi: ClienteApi(
            client: client,
            baseUri: Uri.parse('https://api.example.test/api/v1/'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(DropdownButton<int>), findsNothing);
    final materialInput = find.byKey(const ValueKey('material-input'));
    await tester.ensureVisible(materialInput);
    await tester.enterText(materialInput, 'Resina personalizada');
    await tester.ensureVisible(find.text('Adicionar'));
    await tester.tap(find.text('Adicionar'));
    await tester.pump();

    expect(find.text('Resina personalizada'), findsOneWidget);
  });

  testWidgets('Create-work screen keeps admin navigation and can go back', (
    WidgetTester tester,
  ) async {
    AuthApi.currentSession = null;
    addTearDown(() => AuthApi.currentSession = null);

    await tester.pumpWidget(
      MaterialApp(
        home: const TrabalhosAdminPage(),
        routes: {
          AppRouteNames.adminCriarTrabalhoPath: (_) =>
              const CriarTrabalhoAdminPage(),
        },
      ),
    );
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Voltar'), findsOneWidget);
    expect(find.text('Trabalhos'), findsOneWidget);

    final dateField = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.readOnly,
    );
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();

    final calendar = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    final today = DateTime.now();
    expect(calendar.firstDate, DateTime(today.year, today.month, today.day));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.byType(TrabalhosAdminPage), findsOneWidget);
  });

  testWidgets('Navigates to login when tapping the sign-in button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.ensureVisible(find.text('Iniciar sessão'));
    await tester.tap(find.text('Iniciar sessão'));
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });

  testWidgets('Login does not ask the user to select a profile', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.byKey(const ValueKey('login-email')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
    expect(find.text('Administrador'), findsNothing);
    expect(find.text('Colaborador'), findsNothing);
    expect(find.text('Cliente'), findsNothing);
  });

  testWidgets('Signs in with the API and opens the administrator page', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/token/') {
        return http.Response(
          jsonEncode({'access': 'access-token', 'refresh': 'refresh-token'}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'id': 42,
          'email': 'admin@example.com',
          'perfil': 'administrador',
          'permissoes': <String>[],
        }),
        200,
      );
    });
    addTearDown(client.close);
    addTearDown(() => AuthApi.currentSession = null);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authApi: AuthApi(
            client: client,
            baseUri: Uri.parse('https://api.example.test/api/v1/'),
          ),
        ),
        routes: {AppRoutes.adminPath: (_) => const HomeAdminPage()},
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'admin@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'secret',
    );
    await tester.ensureVisible(find.text('Aceder ao sistema'));
    await tester.tap(find.text('Aceder ao sistema'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeAdminPage), findsOneWidget);
    expect(AuthApi.currentSession?.user.email, 'admin@example.com');
  });

  testWidgets('Signs in with the API and opens the client portal', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/token/') {
        return http.Response(
          jsonEncode({'access': 'access-token', 'refresh': 'refresh-token'}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'id': 43,
          'email': 'cliente@example.com',
          'perfil': 'cliente',
          'permissoes': <String>[],
        }),
        200,
      );
    });
    addTearDown(client.close);
    addTearDown(() => AuthApi.currentSession = null);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authApi: AuthApi(
            client: client,
            baseUri: Uri.parse('https://api.example.test/api/v1/'),
          ),
        ),
        routes: {AppRoutes.clientPath: (_) => const PortalClinicaPage()},
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'cliente@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'secret',
    );
    await tester.ensureVisible(find.text('Aceder ao sistema'));
    await tester.tap(find.text('Aceder ao sistema'));
    await tester.pumpAndSettle();

    expect(find.byType(PortalClinicaPage), findsOneWidget);
    expect(find.text('PORTAL DA CLÍNICA'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/LOGOTIPO PRÓTESE DENTÁRIA ICONE SEM FUNDO.png',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('este perfil ainda não tem'), findsNothing);
  });

  testWidgets('Signs in with the API and opens the collaborator dashboard', (
    WidgetTester tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/token/') {
        return http.Response(
          jsonEncode({'access': 'access-token', 'refresh': 'refresh-token'}),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'id': 44,
          'email': 'colaborador@example.com',
          'perfil': 'colaborador',
          'permissoes': <String>[],
        }),
        200,
      );
    });
    addTearDown(client.close);
    addTearDown(() => AuthApi.currentSession = null);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authApi: AuthApi(
            client: client,
            baseUri: Uri.parse('https://api.example.test/api/v1/'),
          ),
        ),
        routes: {
          AppRoutes.collaboratorPath: (_) => const HomeColaboradorPage(),
        },
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'colaborador@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'secret',
    );
    await tester.ensureVisible(find.text('Aceder ao sistema'));
    await tester.tap(find.text('Aceder ao sistema'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeColaboradorPage), findsOneWidget);
    expect(find.text('Trabalhos'), findsNWidgets(2));
    expect(AuthApi.currentSession?.user.profile, 'colaborador');
  });

  testWidgets('Shows notes and files shared with the client', (
    WidgetTester tester,
  ) async {
    AuthApi.currentSession = const AuthSession(
      accessToken: 'client-token',
      refreshToken: 'refresh-token',
      user: AuthenticatedUser(
        id: 12,
        email: 'cliente@example.com',
        profile: 'cliente',
        permissions: [],
      ),
    );
    addTearDown(() => AuthApi.currentSession = null);

    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer client-token');
      if (request.url.path == '/api/v1/trabalhos/7/') {
        return http.Response(
          jsonEncode({
            'id': 7,
            'encomenda': 184,
            'cliente_nome': 'Clínica Exemplo',
            'criado_em': '2026-10-01T10:00:00Z',
            'paciente_nome': 'Ana Silva',
            'tipo_trabalho_nome': 'Coroa Dissilicato',
            'natureza': 'Digital',
            'observacoes': 'Médico responsável indicado: Dr. Tomás Reis',
            'materiais': ['Dissilicato de litio'],
            'dentes': [11, 21],
            'data_proxima_consulta': '2026-10-15',
            'estado': 'Em Processamento',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/api/v1/trabalhos/7/partilhado/') {
        return http.Response(
          jsonEncode({
            'notas': [
              {
                'id': 14,
                'conteudo': 'A peça está pronta para levantamento.',
                'autor': 'clinica@example.com',
                'criada_em': '2026-11-26T10:00:00Z',
              },
            ],
            'ficheiros': [
              {
                'id': 15,
                'nome': 'scan.stl',
                'categoria': 'documento',
                'tipo_mime': 'model/stl',
                'tamanho_bytes': 120,
                'autor': 'clinica@example.com',
                'enviado_em': '2026-11-26T10:00:00Z',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.url.path == '/api/v1/cliente/mensagens/') {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode([]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        expect(jsonDecode(request.body), {
          'trabalho_id': 7,
          'conteudo': 'Preciso de uma atualização.',
        });
        return http.Response(
          jsonEncode({
            'id': 16,
            'remetente_id': 12,
            'remetente_email': 'cliente@example.com',
            'destinatario_id': 1,
            'destinatario_email': 'admin@example.com',
            'trabalho_id': 7,
            'conteudo': 'Preciso de uma atualização.',
            'enviada_em': '2026-12-15T10:00:00Z',
            'lida_em': null,
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      fail('Pedido inesperado: ${request.method} ${request.url}');
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: DetalhePedidoPage(
          trabalhoId: 7,
          clienteApi: ClienteApi(
            client: client,
            baseUri: Uri.parse('https://api.example.test/api/v1/'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('#PT-2026-184'), findsOneWidget);
    expect(find.text('Dr. Tomás Reis'), findsOneWidget);
    expect(find.text('15/10/2026'), findsOneWidget);
    expect(find.text('11, 21'), findsOneWidget);
    expect(find.text('Dissilicato de litio'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();

    expect(find.text('Informação partilhada'), findsOneWidget);
    expect(find.text('A peça está pronta para levantamento.'), findsOneWidget);
    expect(find.text('scan.stl'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
    expect(find.text('Responder ao laboratório'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Preciso de uma atualização.',
    );
    await tester.ensureVisible(find.text('Enviar nota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar nota'));
    await tester.pumpAndSettle();

    expect(find.text('Mensagem enviada ao laboratório.'), findsOneWidget);
    expect(find.text('Preciso de uma atualização.'), findsOneWidget);
  });
}
