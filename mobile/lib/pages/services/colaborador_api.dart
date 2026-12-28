import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:ficha7_app/pages/services/api_config.dart';
import 'package:ficha7_app/pages/services/auth_api.dart';
import 'package:http/http.dart' as http;

import 'cliente_api.dart' show Notificacao;

DateTime? _readDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}

int? _readInt(Object? value) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  return null;
}

String? _readText(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

List<Map<String, dynamic>> _readObjects(
  Object? value, {
  bool allowMissing = false,
}) {
  if (allowMissing && value == null) return const [];
  if (value is! List) {
    throw const AuthApiException('A API devolveu uma lista inválida.');
  }
  return value.map((item) {
    if (item is! Map<String, dynamic>) {
      throw const AuthApiException('A API devolveu uma lista inválida.');
    }
    return item;
  }).toList();
}

List<String> _readStrings(Object? value, {bool allowMissing = false}) {
  if (allowMissing && value == null) return const [];
  if (value is! List || value.any((item) => item is! String)) {
    throw const AuthApiException('A API devolveu dados inválidos.');
  }
  return List<String>.from(value);
}

List<int> _readInts(Object? value, {bool allowMissing = false}) {
  if (allowMissing && value == null) return const [];
  if (value is! List) {
    throw const AuthApiException('A API devolveu dados inválidos.');
  }
  final values = value.map(_readInt).toList();
  if (values.any((item) => item == null)) {
    throw const AuthApiException('A API devolveu dados inválidos.');
  }
  return values.cast<int>();
}

/// Trabalho visível para o colaborador através de GET trabalhos/.
class ColaboradorTrabalho {
  const ColaboradorTrabalho({
    required this.id,
    required this.cliente,
    required this.paciente,
    required this.tipo,
    required this.estado,
    required this.natureza,
    required this.cor,
    required this.observacoes,
    required this.materiais,
    required this.dentes,
    required this.dataLimite,
    required this.dataProximaConsulta,
    required this.dataFinalizacao,
  });

  final int id;
  final String cliente;
  final String paciente;
  final String tipo;
  final String estado;
  final String? natureza;
  final String? cor;
  final String? observacoes;
  final List<String> materiais;
  final List<int> dentes;
  final DateTime? dataLimite;
  final DateTime? dataProximaConsulta;
  final DateTime? dataFinalizacao;

  factory ColaboradorTrabalho.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    if (id == null) {
      throw const AuthApiException('A API devolveu um trabalho inválido.');
    }
    return ColaboradorTrabalho(
      id: id,
      cliente: _readText(json['cliente_nome']) ?? 'Cliente',
      paciente: _readText(json['paciente_nome']) ?? 'Paciente sem nome',
      tipo: _readText(json['tipo_trabalho_nome']) ?? 'Trabalho',
      estado: _readText(json['estado']) ?? 'Desconhecido',
      natureza: _readText(json['natureza']),
      cor: _readText(json['cor']),
      observacoes: _readText(json['observacoes']),
      materiais: _readStrings(json['materiais']),
      dentes: _readInts(json['dentes'], allowMissing: true),
      dataLimite: _readDate(json['data_limite']),
      dataProximaConsulta: _readDate(json['data_proxima_consulta']),
      dataFinalizacao: _readDate(json['data_finalizacao']),
    );
  }
}

class ColaboradorEtapa {
  const ColaboradorEtapa({
    required this.id,
    required this.nome,
    required this.ordem,
    required this.estado,
    required this.ativa,
    required this.responsavelId,
    required this.responsavel,
  });

  final int id;
  final String nome;
  final int ordem;
  final String estado;
  final bool ativa;
  final int? responsavelId;
  final String? responsavel;

  factory ColaboradorEtapa.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final nome = _readText(json['nome']);
    final ordem = _readInt(json['ordem']);
    final estado = _readText(json['estado']);
    final ativa = json['ativa'];
    if (id == null ||
        nome == null ||
        ordem == null ||
        estado == null ||
        ativa is! bool) {
      throw const AuthApiException('A API devolveu uma etapa inválida.');
    }
    return ColaboradorEtapa(
      id: id,
      nome: nome,
      ordem: ordem,
      estado: estado,
      ativa: ativa,
      responsavelId: _readInt(json['responsavel_id']),
      responsavel: _readText(json['responsavel']),
    );
  }
}

class ColaboradorEtapaModelo {
  const ColaboradorEtapaModelo({
    required this.id,
    required this.nome,
    required this.ordem,
  });

  final int id;
  final String nome;
  final int ordem;

  factory ColaboradorEtapaModelo.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final nome = _readText(json['nome']);
    final ordem = _readInt(json['ordem']);
    if (id == null || nome == null || ordem == null) {
      throw const AuthApiException(
        'A API devolveu uma etapa disponível inválida.',
      );
    }
    return ColaboradorEtapaModelo(id: id, nome: nome, ordem: ordem);
  }
}

class ColaboradorRegistoEtapa {
  const ColaboradorRegistoEtapa({
    required this.etapa,
    required this.resultado,
    required this.colaborador,
    required this.iniciadaEm,
    required this.terminadaEm,
    required this.justificacao,
  });

  final String etapa;
  final String resultado;
  final String colaborador;
  final DateTime? iniciadaEm;
  final DateTime? terminadaEm;
  final String? justificacao;

  factory ColaboradorRegistoEtapa.fromJson(Map<String, dynamic> json) {
    final etapa = _readText(json['etapa']);
    final resultado = _readText(json['resultado']);
    final colaborador = _readText(json['colaborador']);
    if (etapa == null || resultado == null || colaborador == null) {
      throw const AuthApiException(
        'A API devolveu um registo de etapa inválido.',
      );
    }
    return ColaboradorRegistoEtapa(
      etapa: etapa,
      resultado: resultado,
      colaborador: colaborador,
      iniciadaEm: _readDate(json['iniciada_em']),
      terminadaEm: _readDate(json['terminada_em']),
      justificacao: _readText(json['justificacao']),
    );
  }
}

class ColaboradorNota {
  const ColaboradorNota({
    required this.id,
    required this.conteudo,
    required this.autor,
    required this.visivelCliente,
    required this.criadaEm,
  });

  final int id;
  final String conteudo;
  final String? autor;
  final bool visivelCliente;
  final DateTime? criadaEm;

  factory ColaboradorNota.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final conteudo = _readText(json['conteudo']);
    final visivelCliente = json['visivel_cliente'];
    if (id == null || conteudo == null || visivelCliente is! bool) {
      throw const AuthApiException('A API devolveu uma nota inválida.');
    }
    return ColaboradorNota(
      id: id,
      conteudo: conteudo,
      autor: _readText(json['autor']),
      visivelCliente: visivelCliente,
      criadaEm: _readDate(json['criada_em']),
    );
  }
}

class ColaboradorAtividade {
  const ColaboradorAtividade({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.detalhe,
    required this.autor,
    required this.dataHora,
  });

  final String id;
  final String tipo;
  final String titulo;
  final String? detalhe;
  final String? autor;
  final DateTime? dataHora;

  factory ColaboradorAtividade.fromJson(Map<String, dynamic> json) {
    final id = _readText(json['id']);
    final tipo = _readText(json['tipo']) ?? 'atividade';
    final titulo = _readText(json['titulo']);
    if (id == null || titulo == null) {
      throw const AuthApiException(
        'A API devolveu um registo de atividade inválido.',
      );
    }
    return ColaboradorAtividade(
      id: id,
      tipo: tipo,
      titulo: titulo,
      detalhe: _readText(json['detalhe']),
      autor: _readText(json['autor']),
      dataHora: _readDate(json['data_hora']),
    );
  }
}

class ColaboradorExecucao {
  const ColaboradorExecucao({
    required this.estadoTrabalho,
    required this.etapaAtual,
    required this.etapas,
    required this.etapasModeloDisponiveis,
    required this.historico,
    required this.notas,
    required this.atividade,
  });

  final String estadoTrabalho;
  final ColaboradorEtapa? etapaAtual;
  final List<ColaboradorEtapa> etapas;
  final List<ColaboradorEtapaModelo> etapasModeloDisponiveis;
  final List<ColaboradorRegistoEtapa> historico;
  final List<ColaboradorNota> notas;
  final List<ColaboradorAtividade> atividade;

  ColaboradorExecucao comNotas(List<ColaboradorNota> novasNotas) {
    return ColaboradorExecucao(
      estadoTrabalho: estadoTrabalho,
      etapaAtual: etapaAtual,
      etapas: etapas,
      etapasModeloDisponiveis: etapasModeloDisponiveis,
      historico: historico,
      notas: novasNotas,
      atividade: atividade,
    );
  }

  factory ColaboradorExecucao.fromJson(Map<String, dynamic> json) {
    final estadoTrabalho = _readText(json['estado_trabalho']);
    final etapaAtualJson = json['etapa_atual'];
    if (estadoTrabalho == null ||
        (etapaAtualJson != null && etapaAtualJson is! Map<String, dynamic>)) {
      throw const AuthApiException('A API devolveu uma execução inválida.');
    }
    return ColaboradorExecucao(
      estadoTrabalho: estadoTrabalho,
      etapaAtual: etapaAtualJson == null
          ? null
          : ColaboradorEtapa.fromJson(etapaAtualJson),
      etapas: _readObjects(json['etapas'])
          .map(ColaboradorEtapa.fromJson)
          .toList(),
      etapasModeloDisponiveis: _readObjects(json['etapas_modelo_disponiveis'])
          .map(ColaboradorEtapaModelo.fromJson)
          .toList(),
      historico: _readObjects(json['historico'])
          .map(ColaboradorRegistoEtapa.fromJson)
          .toList(),
      notas: _readObjects(
        json['notas'],
        allowMissing: true,
      ).map(ColaboradorNota.fromJson).toList(),
      atividade: _readObjects(
        json['atividade'],
        allowMissing: true,
      ).map(ColaboradorAtividade.fromJson).toList(),
    );
  }
}

/// Serviço de consulta dos trabalhos e da execução do colaborador.
class ColaboradorApi {
  ColaboradorApi({http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      _baseUri = baseUri ?? ApiConfig.baseUri;

  static final ColaboradorApi instance = ColaboradorApi();
  static const _requestTimeout = Duration(seconds: 15);

  final http.Client _client;
  final Uri _baseUri;
  final ValueNotifier<int> notificacoesPorLer = ValueNotifier(0);
  final Map<int, bool> _notificacoesLidas = {};

  Future<List<Notificacao>> listarNotificacoes() async {
    final items = await _getList('notificacoes/');
    final notificacoes = items.map(Notificacao.fromJson).toList();
    _notificacoesLidas
      ..clear()
      ..addEntries(
        notificacoes.map(
          (notificacao) => MapEntry(notificacao.id, notificacao.lida),
        ),
      );
    notificacoesPorLer.value = notificacoes.where((item) => !item.lida).length;
    return notificacoes;
  }

  Future<void> marcarNotificacaoLida(int id) async {
    final response = await _send(
      _client.post(_endpoint('notificacoes/$id/ler/'), headers: _headers),
    );
    _readObject(response);
    if (_notificacoesLidas[id] == false && notificacoesPorLer.value > 0) {
      notificacoesPorLer.value--;
    }
    _notificacoesLidas[id] = true;
  }

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    final items = <Map<String, dynamic>>[];
    final visited = <Uri>{};
    var uri = _endpoint(path);
    while (true) {
      if (!visited.add(uri)) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      final response = await _send(_client.get(uri, headers: _headers));
      final decoded = _decode(response);
      final List<dynamic> page;
      if (decoded is List) {
        page = decoded;
      } else if (decoded is Map<String, dynamic> &&
          decoded['results'] is List) {
        page = decoded['results'] as List<dynamic>;
      } else {
        throw const AuthApiException('A API devolveu uma lista inválida.');
      }
      for (final item in page) {
        if (item is! Map<String, dynamic>) {
          throw const AuthApiException('A API devolveu uma lista inválida.');
        }
        items.add(item);
      }

      if (decoded is! Map<String, dynamic> ||
          decoded['next'] == null ||
          decoded['next'] == '') {
        return items;
      }
      final next = decoded['next'];
      if (next is! String) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      final nextUri = uri.resolve(next);
      if (nextUri.scheme != _baseUri.scheme ||
          nextUri.host != _baseUri.host ||
          nextUri.port != _baseUri.port ||
          !nextUri.path.startsWith(_baseUri.path)) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      uri = nextUri;
    }
  }

  Future<List<ColaboradorTrabalho>> listarTrabalhos() async {
    final items = <Map<String, dynamic>>[];
    final visited = <Uri>{};
    var uri = _endpoint('trabalhos/');

    while (true) {
      if (!visited.add(uri)) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      final response = await _send(_client.get(uri, headers: _headers));
      final decoded = _decode(response);
      final List<dynamic> page;
      if (decoded is List) {
        page = decoded;
      } else if (decoded is Map<String, dynamic> &&
          decoded['results'] is List) {
        page = decoded['results'] as List<dynamic>;
      } else {
        throw const AuthApiException('A API devolveu uma lista inválida.');
      }
      for (final item in page) {
        if (item is! Map<String, dynamic>) {
          throw const AuthApiException('A API devolveu uma lista inválida.');
        }
        items.add(item);
      }

      if (decoded is! Map<String, dynamic> ||
          decoded['next'] == null ||
          decoded['next'] == '') {
        return items.map(ColaboradorTrabalho.fromJson).toList();
      }
      final next = decoded['next'];
      if (next is! String) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      final nextUri = uri.resolve(next);
      if (nextUri.scheme != _baseUri.scheme ||
          nextUri.host != _baseUri.host ||
          nextUri.port != _baseUri.port ||
          !nextUri.path.startsWith(_baseUri.path)) {
        throw const AuthApiException('A API devolveu uma paginação inválida.');
      }
      uri = nextUri;
    }
  }

  Future<List<ColaboradorTrabalho>> listarTrabalhosRealizados() async {
    final response = await _send(
      _client.get(_endpoint('trabalhos/realizados/'), headers: _headers),
    );
    final decoded = _decode(response);
    if (decoded is! List) {
      throw const AuthApiException('A API devolveu uma lista inválida.');
    }
    return decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const AuthApiException('A API devolveu uma lista inválida.');
      }
      return ColaboradorTrabalho.fromJson(item);
    }).toList();
  }

  Future<ColaboradorTrabalho> obterTrabalho(int id) async {
    final response = await _send(
      _client.get(_endpoint('trabalhos/$id/'), headers: _headers),
    );
    return ColaboradorTrabalho.fromJson(_readObject(response));
  }

  Future<ColaboradorExecucao> obterExecucao(int trabalhoId) async {
    final response = await _send(
      _client.get(
        _endpoint('trabalhos/$trabalhoId/execucao/'),
        headers: _headers,
      ),
    );
    return ColaboradorExecucao.fromJson(_readObject(response));
  }

  Future<void> executarAcao({
    required int trabalhoId,
    required String acao,
    int? etapaId,
    int? templateEtapaId,
    String? justificacao,
  }) async {
    final body = <String, Object>{'acao': acao};
    if (etapaId != null) body['etapa_id'] = etapaId;
    if (templateEtapaId != null) {
      body['template_etapa_id'] = templateEtapaId;
    }
    if (justificacao != null) body['justificacao'] = justificacao;

    final response = await _send(
      _client.post(
        _endpoint('trabalhos/$trabalhoId/execucao/etapa/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    _readObject(response);
  }

  Future<ColaboradorNota> adicionarNota({
    required int trabalhoId,
    required String conteudo,
    required bool visivelCliente,
  }) async {
    final response = await _send(
      _client.post(
        _endpoint('trabalhos/$trabalhoId/execucao/'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'conteudo': conteudo,
          'visivel_cliente': visivelCliente,
        }),
      ),
    );
    return ColaboradorNota.fromJson(_readObject(response));
  }

  Uri _endpoint(String path) => _baseUri.resolve(path);

  Map<String, String> get _headers {
    final session = AuthApi.currentSession;
    if (session == null) {
      throw const AuthApiException(
        'Sessão terminada. Inicia sessão novamente.',
      );
    }
    return {
      'Authorization': 'Bearer ${session.accessToken}',
      'Accept': 'application/json',
    };
  }

  Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(_requestTimeout);
    } on TimeoutException {
      throw const AuthApiException('A ligação à API excedeu o tempo limite.');
    } on http.ClientException {
      throw const AuthApiException(
        'Não foi possível contactar a API. Confirma se o backend está ativo.',
      );
    }
  }

  Map<String, dynamic> _readObject(http.Response response) {
    final decoded = _decode(response);
    if (decoded is! Map<String, dynamic>) {
      throw const AuthApiException('A API devolveu uma resposta inválida.');
    }
    return decoded;
  }

  Object? _decode(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw const AuthApiException('A API devolveu uma resposta inválida.');
      }
      throw AuthApiException(
        'A API recusou o pedido (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthApiException(
        _errorMessage(decoded, response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }
}

String _errorMessage(Object? body, int statusCode) {
  if (body is Map<String, dynamic>) {
    final detail = body['detail'];
    if (detail is String && detail.isNotEmpty) return detail;

    final errors = body.entries
        .map((entry) {
          final message = _describeError(entry.value);
          return message.isEmpty ? '' : '${entry.key}: $message';
        })
        .where((message) => message.isNotEmpty)
        .join('; ');
    if (errors.isNotEmpty) return errors;
  }
  return 'A API recusou o pedido ($statusCode).';
}

String _describeError(Object? error) {
  if (error is String) return error;
  if (error is List) {
    return error
        .map(_describeError)
        .where((message) => message.isNotEmpty)
        .join(', ');
  }
  if (error is Map) {
    return error.entries
        .map((entry) => '${entry.key}: ${_describeError(entry.value)}')
        .where((message) => !message.endsWith(': '))
        .join(', ');
  }
  return error?.toString() ?? '';
}
