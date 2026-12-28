import 'package:material_ui/material_ui.dart';

import 'cabecalho_colaborador.dart';
import 'navegacao_inferior_colaborador.dart';
import '../services/auth_api.dart';
import '../services/colaborador_api.dart';
import '../theme/app_colors.dart';

class DetalheTrabalhoColaboradorPage extends StatefulWidget {
  const DetalheTrabalhoColaboradorPage({
    super.key,
    required this.trabalhoId,
    this.colaboradorApi,
  });

  final int trabalhoId;
  final ColaboradorApi? colaboradorApi;

  @override
  State<DetalheTrabalhoColaboradorPage> createState() =>
      _DetalheTrabalhoColaboradorPageState();
}

class _DetalheTrabalhoColaboradorPageState
    extends State<DetalheTrabalhoColaboradorPage> {
  late final ColaboradorApi _api =
      widget.colaboradorApi ?? ColaboradorApi.instance;

  bool _aCarregar = true;
  bool _aExecutarEtapa = false;
  bool _aGuardarNota = false;
  bool _notaVisivelCliente = false;
  final TextEditingController _notaController = TextEditingController();
  String? _erro;
  ColaboradorTrabalho? _trabalho;
  ColaboradorExecucao? _execucao;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _notaController.dispose();
    super.dispose();
  }

  Future<bool> _carregar() async {
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final trabalho = await _api.obterTrabalho(widget.trabalhoId);
      final execucao = await _api.obterExecucao(widget.trabalhoId);
      if (!mounted) return false;
      setState(() {
        _trabalho = trabalho;
        _execucao = execucao;
      });
      return true;
    } on AuthApiException catch (error) {
      if (!mounted) return false;
      setState(() => _erro = error.message);
      return false;
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  bool get _podeGerirTodosOsTrabalhos =>
      AuthApi.currentSession?.user.permissions.contains('gerir_trabalhos') ??
      false;

  bool _podeAtualizarEtapa(ColaboradorEtapa etapa) {
    return _podeGerirTodosOsTrabalhos ||
        etapa.responsavelId == AuthApi.currentSession?.user.id;
  }

  bool _existeOutraEtapaAtiva(
    ColaboradorEtapa etapa,
    ColaboradorExecucao execucao,
  ) {
    return execucao.etapas.any(
      (outra) =>
          outra.id != etapa.id &&
          outra.ativa &&
          (outra.estado == 'em_progresso' || outra.estado == 'standby'),
    );
  }

  Future<void> _pedirAcao({
    required int? etapaId,
    int? templateEtapaId,
    required String acao,
  }) async {
    String? justificacao;
    if (acao == 'standby') {
      justificacao = await _pedirJustificacaoStandby();
      if (justificacao == null) return;
    } else if (acao == 'concluir' || acao == 'cancelar') {
      final confirmada = await _confirmarAcao(acao);
      if (!confirmada) return;
    }

    await _executarAcao(
      acao: acao,
      etapaId: etapaId,
      templateEtapaId: templateEtapaId,
      justificacao: justificacao,
    );
  }

  Future<String?> _pedirJustificacaoStandby() async {
    return showDialog<String>(
      context: context,
      builder: (context) => const _DialogoJustificacaoStandby(),
    );
  }

  Future<bool> _confirmarAcao(String acao) async {
    final concluir = acao == 'concluir';
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.portalSurfaceDark,
            title: Text(
              concluir ? 'Concluir etapa' : 'Reabrir etapa',
              style: const TextStyle(color: AppColors.portalTextPrimary),
            ),
            content: Text(
              concluir
                  ? 'Confirmas que esta etapa está concluída?'
                  : 'A etapa ficará novamente disponível para ser assumida.',
              style: const TextStyle(color: AppColors.portalTextMuted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _executarAcao({
    required String acao,
    required int? etapaId,
    int? templateEtapaId,
    String? justificacao,
  }) async {
    if (_aExecutarEtapa) return;
    setState(() => _aExecutarEtapa = true);
    try {
      await _api.executarAcao(
        trabalhoId: widget.trabalhoId,
        acao: acao,
        etapaId: templateEtapaId == null ? etapaId : null,
        templateEtapaId: templateEtapaId,
        justificacao: justificacao,
      );
      final atualizada = await _carregar();
      if (!mounted) return;
      final mensagem = atualizada
          ? 'Etapa atualizada.'
          : 'A ação foi registada, mas não foi possível atualizar os dados.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    } on AuthApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _aExecutarEtapa = false);
    }
  }

  Future<void> _guardarNota() async {
    if (_aGuardarNota) return;
    final conteudo = _notaController.text.trim();
    if (conteudo.isEmpty) return;

    setState(() => _aGuardarNota = true);
    try {
      final nota = await _api.adicionarNota(
        trabalhoId: widget.trabalhoId,
        conteudo: conteudo,
        visivelCliente: _notaVisivelCliente,
      );
      if (!mounted) return;

      final execucao = _execucao;
      if (execucao != null) {
        setState(() {
          _execucao = execucao.comNotas([
            nota,
            ...execucao.notas.where((existente) => existente.id != nota.id),
          ]);
          _notaController.clear();
          _notaVisivelCliente = false;
        });
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nota guardada.')));
    } on AuthApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _aGuardarNota = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(tituloPagina: 'Detalhe do trabalho'),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
      bottomNavigationBar: NavegacaoInferiorColaborador(
        secaoAtual: ColaboradorSecao.trabalhos,
        api: _api,
      ),
    );
  }

  Widget _buildContent() {
    final trabalho = _trabalho;
    final execucao = _execucao;

    if (_aCarregar && trabalho == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.portalGold),
      );
    }

    return RefreshIndicator(
      color: AppColors.portalGold,
      backgroundColor: AppColors.portalSurfaceDark,
      onRefresh: () async {
        await _carregar();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (_aCarregar || _aExecutarEtapa) ...[
            const LinearProgressIndicator(
              color: AppColors.portalGold,
              backgroundColor: AppColors.portalSurfaceDark,
            ),
            const SizedBox(height: 12),
          ],
          if (_erro != null)
            _buildError()
          else if (trabalho != null && execucao != null) ...[
            _buildWorkHeader(trabalho),
            const SizedBox(height: 16),
            _buildDatas(trabalho),
            const SizedBox(height: 16),
            _buildDadosTrabalho(trabalho),
            const SizedBox(height: 20),
            _buildEtapas(execucao),
            const SizedBox(height: 20),
            _buildHistorico(execucao),
            const SizedBox(height: 20),
            _buildNotas(execucao),
          ],
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 34),
          const SizedBox(height: 12),
          const Text(
            'Não foi possível carregar o trabalho',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _erro!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar de novo'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.portalGold,
              side: const BorderSide(color: AppColors.portalGold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkHeader(ColaboradorTrabalho trabalho) {
    final color = _estadoColor(trabalho.estado);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.portalCardDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.portalBorderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${trabalho.id}',
                  style: const TextStyle(
                    color: AppColors.portalGold,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              _EtiquetaEstado(estado: trabalho.estado, cor: color),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            trabalho.paciente,
            style: const TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            trabalho.tipo,
            style: const TextStyle(
              color: AppColors.portalDescriptionText,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            trabalho.cliente,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatas(ColaboradorTrabalho trabalho) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: _DataItem(
              titulo: 'PRAZO',
              valor: _formatarData(trabalho.dataLimite),
            ),
          ),
          Container(width: 1, height: 58, color: AppColors.portalBorderLight),
          Expanded(
            child: _DataItem(
              titulo: 'PRÓXIMA CONSULTA',
              valor: _formatarData(trabalho.dataProximaConsulta),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDadosTrabalho(ColaboradorTrabalho trabalho) {
    return _Secao(
      titulo: 'Dados do trabalho',
      child: Column(
        children: [
          _InfoLinha(rotulo: 'CLIENTE', valor: trabalho.cliente),
          _InfoLinha(rotulo: 'PACIENTE', valor: trabalho.paciente),
          _InfoLinha(rotulo: 'TIPO', valor: trabalho.tipo),
          if (trabalho.natureza != null)
            _InfoLinha(rotulo: 'NATUREZA', valor: trabalho.natureza!),
          if (trabalho.cor != null)
            _InfoLinha(rotulo: 'COR', valor: trabalho.cor!),
          if (trabalho.dentes.isNotEmpty)
            _InfoLinha(rotulo: 'DENTES', valor: trabalho.dentes.join(', ')),
          if (trabalho.materiais.isNotEmpty)
            _InfoLinha(
              rotulo: 'MATERIAIS',
              valor: trabalho.materiais.join(', '),
            ),
        ],
      ),
    );
  }

  Widget _buildEtapas(ColaboradorExecucao execucao) {
    final atual = execucao.etapaAtual;
    return _Secao(
      titulo: 'Etapas do trabalho',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (atual != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.portalCardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.portalGold.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ETAPA ATUAL',
                    style: TextStyle(
                      color: AppColors.portalGold,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    atual.nome,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (atual.responsavel != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Responsável: ${atual.responsavel}',
                      style: const TextStyle(
                        color: AppColors.portalTextMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (execucao.etapas.isEmpty)
            const Text(
              'Ainda não foram definidas etapas para este trabalho.',
              style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
            )
          else
            for (var index = 0; index < execucao.etapas.length; index++)
              _EtapaLinha(
                etapa: execucao.etapas[index],
                ultima: index == execucao.etapas.length - 1,
                acoes: _buildAcoesEtapa(execucao.etapas[index], execucao),
              ),
          if (execucao.etapasModeloDisponiveis.isNotEmpty) ...[
            if (execucao.etapas.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(color: AppColors.portalBorderLight),
              const SizedBox(height: 8),
            ],
            const Text(
              'Outras intervenções disponíveis',
              style: TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (_existeEtapaAtiva(execucao)) ...[
              const _AcaoEtapaInfo(
                texto:
                    'Termina ou retoma a etapa ativa antes de assumir outra.',
              ),
              const SizedBox(height: 8),
            ],
            for (
              var index = 0;
              index < execucao.etapasModeloDisponiveis.length;
              index++
            )
              _EtapaModeloLinha(
                etapa: execucao.etapasModeloDisponiveis[index],
                ultima: index == execucao.etapasModeloDisponiveis.length - 1,
                aExecutar: _aExecutarEtapa,
                existeEtapaAtiva: _existeEtapaAtiva(execucao),
                onAssumir: () => _pedirAcao(
                  etapaId: null,
                  templateEtapaId: execucao.etapasModeloDisponiveis[index].id,
                  acao: 'assumir',
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget? _buildAcoesEtapa(
    ColaboradorEtapa etapa,
    ColaboradorExecucao execucao,
  ) {
    if (!etapa.ativa) return null;

    switch (etapa.estado) {
      case 'pendente':
        if (_existeOutraEtapaAtiva(etapa, execucao)) {
          return const _AcaoEtapaInfo(
            texto: 'Conclui, retoma ou reabre a etapa ativa antes de assumir outra.',
          );
        }
        return _AcaoEtapaBotao(
          texto: 'Assumir etapa',
          icone: Icons.play_arrow_rounded,
          carregando: _aExecutarEtapa,
          onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'assumir'),
        );
      case 'em_progresso':
        if (!_podeAtualizarEtapa(etapa)) {
          return _AcaoEtapaInfo(
            texto: etapa.responsavel == null
                ? 'A etapa está atribuída a outro colaborador.'
                : 'Em execução por ${etapa.responsavel}.',
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _AcaoEtapaBotao(
              texto: 'Concluir etapa',
              icone: Icons.check_circle_outline,
              carregando: _aExecutarEtapa,
              onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'concluir'),
            ),
            _AcaoEtapaBotao(
              texto: 'Colocar em espera',
              icone: Icons.pause_circle_outline,
              carregando: _aExecutarEtapa,
              onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'standby'),
            ),
            _AcaoEtapaBotao(
              texto: 'Reabrir etapa',
              icone: Icons.replay_rounded,
              carregando: _aExecutarEtapa,
              onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'cancelar'),
            ),
          ],
        );
      case 'standby':
        if (!_podeAtualizarEtapa(etapa)) {
          return _AcaoEtapaInfo(
            texto: etapa.responsavel == null
                ? 'A etapa está em espera.'
                : 'Em espera com ${etapa.responsavel}.',
          );
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _AcaoEtapaBotao(
              texto: 'Retomar etapa',
              icone: Icons.play_circle_outline,
              carregando: _aExecutarEtapa,
              onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'retomar'),
            ),
            _AcaoEtapaBotao(
              texto: 'Reabrir etapa',
              icone: Icons.replay_rounded,
              carregando: _aExecutarEtapa,
              onPressed: () => _pedirAcao(etapaId: etapa.id, acao: 'cancelar'),
            ),
          ],
        );
      default:
        return null;
    }
  }

  bool _existeEtapaAtiva(ColaboradorExecucao execucao) {
    return execucao.etapas.any(
      (etapa) =>
          etapa.ativa &&
          (etapa.estado == 'em_progresso' || etapa.estado == 'standby'),
    );
  }

  Widget _buildHistorico(ColaboradorExecucao execucao) {
    return _Secao(
      titulo: 'Histórico de etapas',
      child: execucao.historico.isEmpty
          ? const Text(
              'Ainda não existem registos de execução.',
              style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
            )
          : Column(
              children: [
                for (final registo in execucao.historico)
                  _HistoricoLinha(registo: registo),
              ],
            ),
    );
  }

  Widget _buildNotas(ColaboradorExecucao execucao) {
    return _Secao(
      titulo: 'Notas do trabalho',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (execucao.notas.isEmpty)
            const Text(
              'Ainda não existem notas para este trabalho.',
              style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
            )
          else
            for (final nota in execucao.notas) _NotaTrabalhoLinha(nota: nota),
          if (execucao.notas.isNotEmpty) ...[
            const SizedBox(height: 4),
            const Divider(color: AppColors.portalBorderLight),
          ],
          TextField(
            controller: _notaController,
            enabled: !_aGuardarNota,
            maxLength: 5000,
            minLines: 3,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nova nota',
              hintText: 'Escreve uma nota sobre o trabalho.',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          Row(
            children: [
              Checkbox(
                value: _notaVisivelCliente,
                onChanged: _aGuardarNota
                    ? null
                    : (value) =>
                          setState(() => _notaVisivelCliente = value ?? false),
                activeColor: AppColors.portalGold,
              ),
              const Expanded(
                child: Text(
                  'Partilhar esta nota com o cliente',
                  style: TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _aGuardarNota || _notaController.text.trim().isEmpty
                  ? null
                  : _guardarNota,
              icon: _aGuardarNota
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined, size: 17),
              label: Text(_aGuardarNota ? 'A guardar' : 'Guardar nota'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogoJustificacaoStandby extends StatefulWidget {
  const _DialogoJustificacaoStandby();

  @override
  State<_DialogoJustificacaoStandby> createState() =>
      _DialogoJustificacaoStandbyState();
}

class _DialogoJustificacaoStandbyState
    extends State<_DialogoJustificacaoStandby> {
  String _justificacao = '';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.portalSurfaceDark,
      title: const Text(
        'Colocar em espera',
        style: TextStyle(color: AppColors.portalTextPrimary),
      ),
      content: TextField(
        autofocus: true,
        maxLength: 2000,
        maxLines: 3,
        onChanged: (value) => setState(() {
          _justificacao = value.trim();
        }),
        decoration: const InputDecoration(
          labelText: 'Motivo',
          hintText: 'Indica por que motivo a etapa fica em espera.',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: _justificacao.isEmpty
              ? null
              : () => Navigator.pop(context, _justificacao),
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: AppColors.portalTextPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.portalSurfaceDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.portalBorderLight),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _DataItem extends StatelessWidget {
  const _DataItem({required this.titulo, required this.valor});

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            valor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLinha extends StatelessWidget {
  const _InfoLinha({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              rotulo,
              style: const TextStyle(
                color: AppColors.portalTextMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EtapaLinha extends StatelessWidget {
  const _EtapaLinha({required this.etapa, required this.ultima, this.acoes});

  final ColaboradorEtapa etapa;
  final bool ultima;
  final Widget? acoes;

  @override
  Widget build(BuildContext context) {
    final color = _estadoColor(etapa.estado);
    return Padding(
      padding: EdgeInsets.only(bottom: ultima ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Text(
                  '${etapa.ordem}',
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      etapa.nome,
                      style: const TextStyle(
                        color: AppColors.portalTextPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (etapa.responsavel != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Responsável: ${etapa.responsavel}',
                        style: const TextStyle(
                          color: AppColors.portalTextMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _EtiquetaEstado(estado: _estadoLabel(etapa.estado), cor: color),
            ],
          ),
          if (acoes != null) ...[
            const SizedBox(height: 8),
            Padding(padding: const EdgeInsets.only(left: 34), child: acoes!),
          ],
        ],
      ),
    );
  }
}

class _EtapaModeloLinha extends StatelessWidget {
  const _EtapaModeloLinha({
    required this.etapa,
    required this.ultima,
    required this.aExecutar,
    required this.existeEtapaAtiva,
    required this.onAssumir,
  });

  final ColaboradorEtapaModelo etapa;
  final bool ultima;
  final bool aExecutar;
  final bool existeEtapaAtiva;
  final VoidCallback onAssumir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultima ? 0 : 12),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.portalGold.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.portalGold.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              '${etapa.ordem}',
              style: const TextStyle(
                color: AppColors.portalGold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              etapa.nome,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: aExecutar || existeEtapaAtiva ? null : onAssumir,
            icon: const Icon(Icons.play_arrow_rounded, size: 16),
            label: const Text('Assumir'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.portalGold,
              side: const BorderSide(color: AppColors.portalGold),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}

class _AcaoEtapaBotao extends StatelessWidget {
  const _AcaoEtapaBotao({
    required this.texto,
    required this.icone,
    required this.carregando,
    required this.onPressed,
  });

  final String texto;
  final IconData icone;
  final bool carregando;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: carregando ? null : onPressed,
      icon: Icon(icone, size: 16),
      label: Text(texto),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.portalGold,
        side: const BorderSide(color: AppColors.portalGold),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _AcaoEtapaInfo extends StatelessWidget {
  const _AcaoEtapaInfo({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(color: AppColors.portalTextMuted, fontSize: 11),
    );
  }
}

class _HistoricoLinha extends StatelessWidget {
  const _HistoricoLinha({required this.registo});

  final ColaboradorRegistoEtapa registo;

  @override
  Widget build(BuildContext context) {
    final data = registo.terminadaEm ?? registo.iniciadaEm;
    final detalhes = [
      registo.resultado,
      registo.colaborador,
      if (data != null) _formatarData(data),
      if (registo.justificacao != null) registo.justificacao!,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(
              Icons.fiber_manual_record,
              color: AppColors.portalGold,
              size: 10,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  registo.etapa,
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detalhes,
                  style: const TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotaTrabalhoLinha extends StatelessWidget {
  const _NotaTrabalhoLinha({required this.nota});

  final ColaboradorNota nota;

  @override
  Widget build(BuildContext context) {
    final detalhes = [
      if (nota.autor != null) nota.autor!,
      if (nota.criadaEm != null) _formatarData(nota.criadaEm),
      nota.visivelCliente ? 'Visível ao cliente' : 'Nota interna',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            nota.conteudo,
            style: const TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detalhes,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _EtiquetaEstado extends StatelessWidget {
  const _EtiquetaEstado({required this.estado, required this.cor});

  final String estado;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cor.withValues(alpha: 0.4)),
      ),
      child: Text(
        estado.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: cor,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

String _estadoLabel(String estado) {
  return switch (estado.toLowerCase()) {
    'pendente' => 'Por iniciar',
    'em_progresso' => 'Em processamento',
    'concluida' => 'Concluída',
    'standby' => 'Em espera',
    'cancelado' => 'Cancelada',
    _ => estado.replaceAll('_', ' '),
  };
}

Color _estadoColor(String estado) {
  final normalized = estado.toLowerCase();
  if (normalized.contains('conclu') || normalized.contains('entreg')) {
    return AppColors.greenOnline;
  }
  if (normalized.contains('espera') ||
      normalized.contains('standby') ||
      normalized == 'standby') {
    return const Color(0xFFD9822B);
  }
  if (normalized.contains('cancel')) return Colors.redAccent;
  if (normalized.contains('process') ||
      normalized.contains('progres') ||
      normalized == 'em_progresso') {
    return AppColors.portalCyan;
  }
  return AppColors.portalGold;
}

String _formatarData(DateTime? date) {
  if (date == null) return 'Por definir';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}
