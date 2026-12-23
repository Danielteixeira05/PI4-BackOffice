import 'dart:convert';
import 'dart:typed_data';

import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:ficha7_app/pages/services/cliente_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() {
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
  });

  tearDown(() {
    AuthApi.currentSession = null;
  });

  test(
    'uses the authenticated API for client orders and notifications',
    () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Bearer client-token');

        switch (request.url.path) {
          case '/api/v1/trabalhos/':
            return http.Response(
              jsonEncode([
                {
                  'id': 7,
                  'paciente_nome': 'Ana Silva',
                  'tipo_trabalho_nome': 'Coroa',
                  'estado': 'Em Prova',
                },
              ]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          case '/api/v1/trabalhos/7/':
            return http.Response(
              jsonEncode({
                'id': 7,
                'paciente_nome': 'Ana Silva',
                'tipo_trabalho_nome': 'Coroa',
                'estado': 'Em Prova',
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          case '/api/v1/trabalhos/7/partilhado/':
            return http.Response(
              jsonEncode({
                'notas': [
                  {
                    'id': 14,
                    'conteudo': 'A peça está pronta.',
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
          case '/api/v1/trabalhos/7/ficheiros/15/download/':
            return http.Response.bytes([1, 2, 3], 200);
          case '/api/v1/notificacoes/':
            return http.Response(
              jsonEncode([
                {
                  'id': 9,
                  'titulo': 'Atualização',
                  'conteudo': 'O trabalho avançou.',
                  'trabalho': 7,
                  'criada_em': '2026-11-26T10:00:00Z',
                },
              ]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          case '/api/v1/notificacoes/9/ler/':
            return http.Response(
              '{}',
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          default:
            fail('Pedido inesperado: ${request.method} ${request.url}');
        }
      });
      addTearDown(client.close);
      final api = ClienteApi(
        client: client,
        baseUri: Uri.parse('https://api.example.test/api/v1/'),
      );

      final trabalhos = await api.listarTrabalhos();
      final trabalho = await api.obterTrabalho(7);
      final conteudo = await api.obterConteudoPartilhado(7);
      final ficheiro = await api.transferirFicheiro(7, 15);
      final notificacoes = await api.listarNotificacoes();
      await api.marcarNotificacaoLida(9);

      expect(trabalhos.single.pacienteNome, 'Ana Silva');
      expect(trabalho.id, 7);
      expect(conteudo.notas.single.conteudo, 'A peça está pronta.');
      expect(conteudo.ficheiros.single.tipoMime, 'model/stl');
      expect(ficheiro, [1, 2, 3]);
      expect(notificacoes.single.trabalhoId, 7);
      expect(requests, [
        'GET /api/v1/trabalhos/',
        'GET /api/v1/trabalhos/7/',
        'GET /api/v1/trabalhos/7/partilhado/',
        'GET /api/v1/trabalhos/7/ficheiros/15/download/',
        'GET /api/v1/notificacoes/',
        'POST /api/v1/notificacoes/9/ler/',
      ]);
    },
  );

  test(
    'loads the catalog and creates a client order through the API',
    () async {
      final requests = <http.BaseRequest>[];
      final client = MockClient((request) async {
        requests.add(request);
        expect(request.headers['Authorization'], 'Bearer client-token');
        if (request.url.path == '/api/v1/cliente/catalogo/') {
          return http.Response(
            jsonEncode({
              'tipos_trabalho': [
                {'id': 5, 'nome': 'Coroa'},
              ],
              'materiais': [
                {'id': 8, 'nome': 'Zircónia'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        expect(request.url.path, '/api/v1/cliente/pedidos/');
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {
          'paciente_nome': 'Ana Silva',
          'paciente_idade': 42,
          'paciente_sexo': 'F',
          'tipo_trabalho_id': 5,
          'natureza': 'Digital',
          'materiais': ['Zircónia', 'Resina personalizada'],
          'dentes': [11, 21],
          'observacoes': 'Pedido prioritário',
          'data_proxima_consulta': '2026-12-10',
        });
        return http.Response(
          jsonEncode({
            'encomenda_id': 31,
            'trabalho_id': 42,
            'estado': 'pendente',
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final api = ClienteApi(
        client: client,
        baseUri: Uri.parse('https://api.example.test/api/v1/'),
      );

      final catalogo = await api.obterCatalogo();
      final pedido = await api.criarPedido(
        pacienteNome: 'Ana Silva',
        pacienteIdade: 42,
        pacienteSexo: 'F',
        tipoTrabalhoId: 5,
        natureza: 'Digital',
        materiais: ['Zircónia', 'Resina personalizada'],
        dentes: [11, 21],
        observacoes: 'Pedido prioritário',
        proximaConsulta: DateTime(2026, 12, 10),
      );

      expect(catalogo.tiposTrabalho.single.nome, 'Coroa');
      expect(catalogo.materiais.single.id, 8);
      expect(pedido.encomendaId, 31);
      expect(pedido.trabalhoId, 42);
      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        ['GET /api/v1/cliente/catalogo/', 'POST /api/v1/cliente/pedidos/'],
      );
    },
  );

  test(
    'sends client order attachments as authenticated multipart data',
    () async {
      final client = MockClient.streaming((request, bodyStream) async {
        expect(request, isA<http.MultipartRequest>());
        final multipart = request as http.MultipartRequest;
        expect(multipart.headers['Authorization'], 'Bearer client-token');
        expect(multipart.fields['paciente_nome'], 'Ana Silva');
        expect(multipart.fields['tipo_trabalho_id'], '5');
        expect(multipart.fields['materiais[0]'], 'Zircónia');
        expect(multipart.fields['dentes[1]'], '21');
        expect(multipart.files.single.field, 'ficheiros');
        expect(multipart.files.single.filename, 'fotografia.png');
        expect(multipart.files.single.length, 3);
        final body = utf8.decode(
          await bodyStream.toBytes(),
          allowMalformed: true,
        );
        expect(body, contains('name="ficheiros"; filename="fotografia.png"'));

        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'encomenda_id': 31,
                'trabalho_id': 42,
                'estado': 'pendente',
              }),
            ),
          ),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final api = ClienteApi(
        client: client,
        baseUri: Uri.parse('https://api.example.test/api/v1/'),
      );

      final pedido = await api.criarPedido(
        pacienteNome: 'Ana Silva',
        tipoTrabalhoId: 5,
        natureza: 'Digital',
        materiais: ['Zircónia'],
        dentes: [11, 21],
        ficheiros: [
          AnexoPedido(
            nome: 'fotografia.png',
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ],
      );

      expect(pedido.trabalhoId, 42);
    },
  );

  test('shows attachment validation errors returned by the API', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'ficheiros': {
            'ficheiro': ['O conteúdo não corresponde ao formato selecionado.'],
          },
        }),
        400,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    addTearDown(client.close);
    final api = ClienteApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await expectLater(
      api.criarPedido(
        pacienteNome: 'Ana Silva',
        tipoTrabalhoId: 5,
        natureza: 'Digital',
        materiais: [],
        dentes: [],
        ficheiros: [
          AnexoPedido(
            nome: 'fotografia.png',
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ],
      ),
      throwsA(
        isA<AuthApiException>().having(
          (error) => error.message,
          'message',
          'O conteúdo não corresponde ao formato selecionado.',
        ),
      ),
    );
  });

  test('loads and sends work messages and uploads a work attachment', () async {
    final client = MockClient.streaming((request, bodyStream) async {
      expect(request.headers['Authorization'], 'Bearer client-token');
      if (request.method == 'GET') {
        expect(request.url.path, '/api/v1/cliente/mensagens/');
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode([
                {
                  'id': 44,
                  'remetente_id': 12,
                  'remetente_email': 'cliente@example.com',
                  'destinatario_id': 3,
                  'destinatario_email': 'admin@example.com',
                  'trabalho_id': 7,
                  'conteudo': 'Estado do trabalho?',
                  'enviada_em': '2026-12-15T10:00:00Z',
                  'lida_em': null,
                },
              ]),
            ),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.url.path == '/api/v1/cliente/mensagens/') {
        expect(jsonDecode(utf8.decode(await bodyStream.toBytes())), {
          'trabalho_id': 7,
          'conteudo': 'Preciso de uma atualização.',
        });
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'id': 45,
                'remetente_id': 12,
                'remetente_email': 'cliente@example.com',
                'destinatario_id': 3,
                'destinatario_email': 'admin@example.com',
                'trabalho_id': 7,
                'conteudo': 'Preciso de uma atualização.',
                'enviada_em': '2026-12-15T10:01:00Z',
                'lida_em': null,
              }),
            ),
          ),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      expect(request.url.path, '/api/v1/trabalhos/7/cliente/ficheiros/');
      expect(request, isA<http.MultipartRequest>());
      final multipart = request as http.MultipartRequest;
      expect(multipart.files.single.field, 'ficheiro');
      expect(multipart.files.single.filename, 'fotografia.png');
      await bodyStream.toBytes();
      return http.StreamedResponse(
        Stream.value(utf8.encode('{"id":91}')),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ClienteApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    final mensagens = await api.listarMensagens();
    final enviada = await api.enviarMensagemCliente(
      trabalhoId: 7,
      conteudo: 'Preciso de uma atualização.',
    );
    await api.enviarFicheiroTrabalho(
      7,
      AnexoPedido(nome: 'fotografia.png', bytes: Uint8List.fromList([1, 2, 3])),
    );

    expect(mensagens.single.trabalhoId, 7);
    expect(enviada.conteudo, 'Preciso de uma atualização.');
  });
}
