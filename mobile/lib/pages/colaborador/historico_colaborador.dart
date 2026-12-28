import 'package:material_ui/material_ui.dart';

import 'navegacao_inferior_colaborador.dart';
import 'cabecalho_colaborador.dart';
import '../route_names.dart';
import '../services/auth_api.dart';
import '../services/colaborador_api.dart';
import '../theme/app_colors.dart';

class HistoricoColaboradorPage extends StatefulWidget {
  const HistoricoColaboradorPage({super.key, this.colaboradorApi});

  final ColaboradorApi? colaboradorApi;

  @override
  State<HistoricoColaboradorPage> createState() =>
      _HistoricoColaboradorPageState();
}

class _HistoricoColaboradorPageState extends State<HistoricoColaboradorPage> {
  late final ColaboradorApi _api =
      widget.colaboradorApi ?? ColaboradorApi.instance;

  bool _aCarregar = true;
  String? _erro;
  List<ColaboradorTrabalho> _trabalhos = const [];
  List<_AtividadeTrabalho> _atividade = const [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _aCarregar = true;
      _erro = null;
    });
    try {
      final trabalhos = await _api.listarTrabalhosRealizados();
      final ativos = await _api.listarTrabalhos();
      final porId = <int, ColaboradorTrabalho>{
        for (final trabalho in [...trabalhos, ...ativos]) trabalho.id: trabalho,
      };

      final atividade = <_AtividadeTrabalho>[];
      for (final trabalho in porId.values) {
        try {
          final execucao = await _api.obterExecucao(trabalho.id);
          for (final evento in execucao.atividade) {
            atividade.add(
              _AtividadeTrabalho(trabalho: trabalho, evento: evento),
            );
          }
        } on AuthApiException {
          // Um trabalho pode deixar de estar acessível durante a atualização.
        }
      }
      atividade.sort((a, b) {
        final aData = a.evento.dataHora;
        final bData = b.evento.dataHora;
        if (aData == null && bData == null) return 0;
        if (aData == null) return 1;
        if (bData == null) return -1;
        return bData.compareTo(aData);
      });
      if (!mounted) return;
      setState(() {
        _trabalhos = trabalhos;
        _atividade = atividade;
      });
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() => _erro = error.message);
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  void _abrirTrabalho(ColaboradorTrabalho trabalho) {
    Navigator.of(context).pushNamed(
      AppRouteNames.collaboratorWorkDetailPath,
      arguments: trabalho.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(tituloPagina: 'Histórico'),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
      bottomNavigationBar: NavegacaoInferiorColaborador(
        secaoAtual: ColaboradorSecao.historico,
        api: _api,
      ),
    );
  }

  Widget _buildContent() {
    if (_aCarregar && _trabalhos.isEmpty && _erro == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.portalGold),
      );
    }

    return RefreshIndicator(
      color: AppColors.portalGold,
      backgroundColor: AppColors.portalSurfaceDark,
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          const Text(
            'PRODUÇÃO',
            style: TextStyle(
              color: AppColors.portalGold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Histórico de atividade',
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Acompanhe as alterações, etapas e notas dos seus trabalhos.',
            style: TextStyle(
              color: AppColors.portalDescriptionText,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          if (_aCarregar)
            const LinearProgressIndicator(
              color: AppColors.portalGold,
              backgroundColor: AppColors.portalSurfaceDark,
            ),
          if (_erro != null)
            _buildError()
          else ...[
            _buildLinhaTemporal(),
            const SizedBox(height: 24),
            const Text(
              'TRABALHOS CONCLUÍDOS',
              style: TextStyle(
                color: AppColors.portalGold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            if (_trabalhos.isEmpty)
              const _EstadoHistorico(
                icone: Icons.history_rounded,
                titulo: 'Ainda não há trabalhos concluídos',
                descricao: 'Os trabalhos concluídos aparecerão aqui.',
              )
            else ...[
              Text(
                '${_trabalhos.length} ${_trabalhos.length == 1 ? 'trabalho concluído' : 'trabalhos concluídos'}',
                style: const TextStyle(
                  color: AppColors.portalTextMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              for (final trabalho in _trabalhos) ...[
                _TrabalhoHistoricoCard(
                  trabalho: trabalho,
                  onTap: () => _abrirTrabalho(trabalho),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildLinhaTemporal() {
    if (_atividade.isEmpty) {
      return const _EstadoHistorico(
        icone: Icons.timeline_outlined,
        titulo: 'Sem atividade registada',
        descricao: 'As alterações dos trabalhos aparecerão aqui.',
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Column(
        children: [
          for (var index = 0; index < _atividade.length; index++)
            _LinhaAtividade(
              atividade: _atividade[index],
              ultimo: index == _atividade.length - 1,
              onTap: () => _abrirTrabalho(_atividade[index].trabalho),
            ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return _EstadoHistorico(
      icone: Icons.error_outline,
      titulo: 'Não foi possível carregar o histórico',
      descricao: _erro!,
      acao: OutlinedButton.icon(
        onPressed: _carregar,
        icon: const Icon(Icons.refresh),
        label: const Text('Tentar de novo'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.portalGold,
          side: const BorderSide(color: AppColors.portalGold),
        ),
      ),
    );
  }
}

class _AtividadeTrabalho {
  const _AtividadeTrabalho({required this.trabalho, required this.evento});

  final ColaboradorTrabalho trabalho;
  final ColaboradorAtividade evento;
}

class _LinhaAtividade extends StatelessWidget {
  const _LinhaAtividade({
    required this.atividade,
    required this.ultimo,
    required this.onTap,
  });

  final _AtividadeTrabalho atividade;
  final bool ultimo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final evento = atividade.evento;
    final trabalho = atividade.trabalho;
    final data = evento.dataHora == null
        ? 'Data indisponível'
        : _formatarDataHora(evento.dataHora!);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _corAtividade(evento.tipo),
                    border: Border.all(
                      color: _corAtividade(evento.tipo).withValues(alpha: 0.5),
                      width: 3,
                    ),
                  ),
                ),
                if (!ultimo)
                  Container(
                    width: 1,
                    height: 58,
                    color: AppColors.portalBorderLight,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    evento.titulo,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '#${trabalho.id} · ${trabalho.paciente}',
                    style: const TextStyle(
                      color: AppColors.portalGold,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (evento.detalhe != null &&
                      evento.detalhe!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      evento.detalhe!,
                      style: const TextStyle(
                        color: AppColors.portalTextMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    [if (evento.autor != null) evento.autor!, data].join(' · '),
                    style: const TextStyle(
                      color: AppColors.portalDescriptionText,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrabalhoHistoricoCard extends StatelessWidget {
  const _TrabalhoHistoricoCard({required this.trabalho, required this.onTap});

  final ColaboradorTrabalho trabalho;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = trabalho.dataFinalizacao;
    final dataTexto = data == null
        ? 'Data de conclusão indisponível'
        : 'Concluído a ${_formatarData(data)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.portalSurfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.portalBorderLight),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.greenOnline.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.check_circle_outline,
                color: AppColors.greenOnline,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${trabalho.id} · ${trabalho.paciente}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${trabalho.tipo} · ${trabalho.cliente}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalTextMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dataTexto,
                    style: const TextStyle(
                      color: AppColors.portalDescriptionText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.portalTextMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoHistorico extends StatelessWidget {
  const _EstadoHistorico({
    required this.icone,
    required this.titulo,
    required this.descricao,
    this.acao,
  });

  final IconData icone;
  final String titulo;
  final String descricao;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Column(
        children: [
          Icon(icone, color: AppColors.portalGold, size: 34),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            descricao,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 12,
            ),
          ),
          if (acao != null) ...[const SizedBox(height: 14), acao!],
        ],
      ),
    );
  }
}

String _formatarData(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _formatarDataHora(DateTime date) {
  final local = date.toLocal();
  return '${_formatarData(local)} às ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

Color _corAtividade(String tipo) {
  if (tipo.contains('nota')) return AppColors.portalCyan;
  if (tipo.contains('ficheiro')) return AppColors.greenOnline;
  if (tipo.contains('etapa')) return AppColors.portalGold;
  return AppColors.portalTextMuted;
}
