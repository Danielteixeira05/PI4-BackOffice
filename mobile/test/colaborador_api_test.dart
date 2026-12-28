import 'dart:convert';

import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:ficha7_app/pages/services/colaborador_api.dart';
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
      ),
    );
  });

  tearDown(() {
    AuthApi.currentSession = null;
  });

  test(
    'loads the work list, work details, and execution for a collaborator',
    () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Bearer collaborator-token');

        switch (request.url.path) {
          case '/api/v1/trabalhos/':
            return http.Response(
              jsonEncode([_workJson()]),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          case '/api/v1/trabalhos/realizados/':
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
                'historico': [
                  {
                    'etapa': 'Fresagem CAD/CAM',
                    'resultado': 'Atribuída',
                    'colaborador': 'Filipe Martins',
                    'iniciada_em': '2026-12-15T09:30:00Z',
                    'terminada_em': null,
                    'justificacao': null,
                  },
                ],
                'notas': [
                  {
                    'id': 12,
                    'conteudo': 'Confirmar a cor antes da finalização.',
                    'autor': 'filipe@example.com',
                    'visivel_cliente': false,
                    'criada_em': '2026-12-15T10:00:00Z',
                  },
                ],
                'atividade': [
                  {
                    'id': 'auditoria-7',
                    'tipo': 'etapa_trabalho',
                    'titulo': 'Etapa assumida',
                    'detalhe':
                        'Por Iniciar → Em Processamento · Fresagem CAD/CAM',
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

      final trabalhos = await api.listarTrabalhos();
      final realizados = await api.listarTrabalhosRealizados();
      final trabalho = await api.obterTrabalho(27);
      final execucao = await api.obterExecucao(27);

      expect(trabalhos.single.paciente, 'Ana Silva');
      expect(realizados.single.id, 27);
      expect(trabalho.dentes, [11, 21]);
      expect(trabalho.materiais, ['Dissilicato']);
      expect(execucao.etapaAtual?.nome, 'Fresagem CAD/CAM');
      expect(execucao.etapas.single.responsavel, 'Filipe Martins');
      expect(execucao.historico.single.resultado, 'Atribuída');
      expect(
        execucao.notas.single.conteudo,
        'Confirmar a cor antes da finalização.',
      );
      expect(execucao.notas.single.visivelCliente, isFalse);
      expect(execucao.atividade.single.titulo, 'Etapa assumida');
      expect(requests, [
        'GET /api/v1/trabalhos/',
        'GET /api/v1/trabalhos/realizados/',
        'GET /api/v1/trabalhos/27/',
        'GET /api/v1/trabalhos/27/execucao/',
      ]);
    },
  );

  test('rejects pagination links to a different host', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'results': <Object>[],
          'next': 'https://other.example.test/api/v1/trabalhos/?page=2',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await expectLater(api.listarTrabalhos(), throwsA(isA<AuthApiException>()));
  });

  test(
    'loads and marks collaborator notifications through the authenticated API',
    () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Bearer collaborator-token');
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode([
              {
                'id': 11,
                'tipo': 'etapa_disponivel',
                'titulo': 'Nova etapa disponível: Polimento',
                'conteudo': 'Trabalho #27.',
                'trabalho': 27,
                'criada_em': '2026-12-15T10:00:00Z',
                'lida_em': null,
              },
              {
                'id': 10,
                'tipo': 'trabalho_disponivel',
                'titulo': 'Novo trabalho disponível',
                'conteudo': 'Trabalho #26.',
                'trabalho': 26,
                'criada_em': '2026-12-14T10:00:00Z',
                'lida_em': '2026-12-14T11:00:00Z',
              },
            ]),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        expect(request.method, 'POST');
        return http.Response(
          jsonEncode({'id': 11, 'lida_em': '2026-12-15T11:00:00Z'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(client.close);
      final api = ColaboradorApi(
        client: client,
        baseUri: Uri.parse('https://api.example.test/api/v1/'),
      );

      final notifications = await api.listarNotificacoes();
      expect(notifications.map((item) => item.id), [11, 10]);
      expect(api.notificacoesPorLer.value, 1);
      await api.marcarNotificacaoLida(11);

      expect(api.notificacoesPorLer.value, 0);
      expect(requests, [
        'GET /api/v1/notificacoes/',
        'POST /api/v1/notificacoes/11/ler/',
      ]);
    },
  );

  test(
    'surfaces 401, 403, and 404 notification responses with status codes',
    () async {
      for (final statusCode in [401, 403, 404]) {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'detail': 'Pedido recusado.'}),
            statusCode,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
        addTearDown(client.close);
        final api = ColaboradorApi(
          client: client,
          baseUri: Uri.parse('https://api.example.test/api/v1/'),
        );

        await expectLater(
          api.listarNotificacoes(),
          throwsA(
            isA<AuthApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
      }
    },
  );

  test('posts stage actions with the required fields', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/trabalhos/27/execucao/etapa/');
      expect(request.headers['Authorization'], 'Bearer collaborator-token');
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
        jsonEncode({'detail': 'Etapa atualizada.'}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await api.executarAcao(trabalhoId: 27, acao: 'assumir', etapaId: 5);
    await api.executarAcao(
      trabalhoId: 27,
      acao: 'standby',
      etapaId: 5,
      justificacao: 'A aguardar material',
    );
    await api.executarAcao(trabalhoId: 27, acao: 'assumir', templateEtapaId: 9);

    expect(bodies, [
      {'acao': 'assumir', 'etapa_id': 5},
      {'acao': 'standby', 'etapa_id': 5, 'justificacao': 'A aguardar material'},
      {'acao': 'assumir', 'template_etapa_id': 9},
    ]);
  });

  test('creates a note with its explicit client-visibility setting', () async {
    Map<String, dynamic>? submittedBody;
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/trabalhos/27/execucao/');
      expect(request.headers['Authorization'], 'Bearer collaborator-token');
      submittedBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'id': 14,
          'conteudo': 'Nota para a equipa.',
          'autor': 'filipe@example.com',
          'visivel_cliente': true,
          'criada_em': '2026-12-16T10:00:00Z',
        }),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    final nota = await api.adicionarNota(
      trabalhoId: 27,
      conteudo: 'Nota para a equipa.',
      visivelCliente: true,
    );

    expect(submittedBody, {
      'conteudo': 'Nota para a equipa.',
      'visivel_cliente': true,
    });
    expect(nota.id, 14);
    expect(nota.visivelCliente, isTrue);
  });

  test('returns field-level stage validation errors', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'justificacao': ['Indica o motivo para colocar a etapa em standby.'],
        }),
        400,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);
    final api = ColaboradorApi(
      client: client,
      baseUri: Uri.parse('https://api.example.test/api/v1/'),
    );

    await expectLater(
      api.executarAcao(trabalhoId: 27, acao: 'standby', etapaId: 5),
      throwsA(
        isA<AuthApiException>().having(
          (error) => error.message,
          'message',
          'justificacao: Indica o motivo para colocar a etapa em standby.',
        ),
      ),
    );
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
