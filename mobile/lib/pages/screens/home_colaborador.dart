import 'package:material_ui/material_ui.dart';

import '../colaborador/cabecalho_colaborador.dart';
import '../colaborador/navegacao_inferior_colaborador.dart';
import '../route_names.dart';
import '../services/auth_api.dart';
import '../services/colaborador_api.dart';
import '../services/trabalho_estado_filtro.dart';
import '../theme/app_colors.dart';

class HomeColaboradorPage extends StatefulWidget {
  const HomeColaboradorPage({super.key, this.colaboradorApi});

  final ColaboradorApi? colaboradorApi;

  @override
  State<HomeColaboradorPage> createState() => _HomeColaboradorPageState();
}

class _HomeColaboradorPageState extends State<HomeColaboradorPage> {
  late final ColaboradorApi _api =
      widget.colaboradorApi ?? ColaboradorApi.instance;

  bool _aCarregar = true;
  String? _erro;
  List<ColaboradorTrabalho> _trabalhos = const [];
  String? _filtroTrabalhos;
  final GlobalKey _listaTrabalhosKey = GlobalKey();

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
      final trabalhos = await _api.listarTrabalhos();
      if (!mounted) return;
      setState(() => _trabalhos = trabalhos);
      try {
        await _api.listarNotificacoes();
      } on AuthApiException {
        // A falha do contador não impede a consulta dos trabalhos.
      }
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

  void _filtrarTrabalhos(String filtro) {
    setState(() => _filtroTrabalhos = filtro);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _listaTrabalhosKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          alignment: 0.05,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(),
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
    if (_aCarregar && _trabalhos.isEmpty && _erro == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.portalGold),
      );
    }

    final trabalhosVisiveis = _trabalhos
        .where(
          (trabalho) => TrabalhoEstadoFiltro.corresponde(
            _filtroTrabalhos,
            trabalho.estado,
          ),
        )
        .toList();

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
            'Trabalhos',
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Consulte os trabalhos disponíveis para a sua equipa.',
            style: TextStyle(
              color: AppColors.portalDescriptionText,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          if (_erro != null)
            _buildError()
          else if (_trabalhos.isEmpty)
            _buildEmpty()
          else ...[
            _buildResumo(),
            const SizedBox(height: 22),
            Row(
              key: _listaTrabalhosKey,
              children: [
                Expanded(
                  child: Text(
                    TrabalhoEstadoFiltro.label(_filtroTrabalhos) ??
                        'Todos os trabalhos',
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (_filtroTrabalhos != null)
                  TextButton(
                    onPressed: () => setState(() => _filtroTrabalhos = null),
                    child: const Text('Ver todos'),
                  ),
                Text(
                  '${trabalhosVisiveis.length} ${trabalhosVisiveis.length == 1 ? 'trabalho' : 'trabalhos'}',
                  style: const TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (trabalhosVisiveis.isEmpty)
              const _MensagemEstado(
                icone: Icons.filter_list_off,
                titulo: 'Sem trabalhos neste estado',
                descricao:
                    'Selecione outro resumo ou consulte todos os trabalhos.',
              )
            else
              for (final trabalho in trabalhosVisiveis) ...[
                _TrabalhoCard(
                  trabalho: trabalho,
                  onTap: () => _abrirTrabalho(trabalho),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ],
      ),
    );
  }

  Widget _buildResumo() {
    final emProcessamento = _trabalhos.where((trabalho) {
      final estado = trabalho.estado.toLowerCase();
      return estado.contains('processamento') || estado.contains('progresso');
    }).length;
    final porIniciar = _trabalhos.where((trabalho) {
      final estado = trabalho.estado.toLowerCase();
      return estado.contains('por iniciar') || estado == 'pendente';
    }).length;
    final emEspera = _trabalhos.where((trabalho) {
      final estado = trabalho.estado.toLowerCase();
      return estado.contains('espera') || estado.contains('standby');
    }).length;

    return Row(
      children: [
        Expanded(
          child: _ResumoEstado(
            valor: emProcessamento,
            rotulo: 'Em execução',
            cor: AppColors.portalCyan,
            selecionado: _filtroTrabalhos == 'processing',
            onTap: () => _filtrarTrabalhos('processing'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResumoEstado(
            valor: porIniciar,
            rotulo: 'Por iniciar',
            cor: AppColors.portalGold,
            selecionado: _filtroTrabalhos == 'to-start',
            onTap: () => _filtrarTrabalhos('to-start'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ResumoEstado(
            valor: emEspera,
            rotulo: 'Em espera',
            cor: const Color(0xFFD9822B),
            selecionado: _filtroTrabalhos == 'waiting',
            onTap: () => _filtrarTrabalhos('waiting'),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return _MensagemEstado(
      icone: Icons.error_outline,
      titulo: 'Não foi possível carregar os trabalhos',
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

  Widget _buildEmpty() {
    return const _MensagemEstado(
      icone: Icons.inventory_2_outlined,
      titulo: 'Sem trabalhos disponíveis',
      descricao:
          'Quando existirem trabalhos visíveis para si, aparecerão aqui.',
    );
  }
}

class _ResumoEstado extends StatelessWidget {
  const _ResumoEstado({
    required this.valor,
    required this.rotulo,
    required this.cor,
    required this.selecionado,
    required this.onTap,
  });

  final int valor;
  final String rotulo;
  final Color cor;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.portalSurfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selecionado ? cor : AppColors.portalBorderLight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$valor',
                style: TextStyle(
                  color: cor,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                rotulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.portalTextMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrabalhoCard extends StatelessWidget {
  const _TrabalhoCard({required this.trabalho, required this.onTap});

  final ColaboradorTrabalho trabalho;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final natureza = trabalho.natureza;
    final estadoColor = _estadoColor(trabalho.estado);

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
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.portalRoleBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                natureza?.toLowerCase().contains('digit') == true
                    ? Icons.description_outlined
                    : Icons.view_in_ar_outlined,
                color: AppColors.portalCyan,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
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
                          ),
                        ),
                      ),
                      _EtiquetaEstado(
                        estado: trabalho.estado,
                        cor: estadoColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    trabalho.paciente,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trabalho.tipo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalTextMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trabalho.cliente,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalDescriptionText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_outlined,
                        size: 14,
                        color: AppColors.portalGold,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Prazo: ${_formatarData(trabalho.dataLimite)}',
                          style: const TextStyle(
                            color: AppColors.portalTextMuted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.portalTextMuted),
          ],
        ),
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

class _MensagemEstado extends StatelessWidget {
  const _MensagemEstado({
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
      width: double.infinity,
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

Color _estadoColor(String estado) {
  final normalized = estado.toLowerCase();
  if (normalized.contains('conclu') || normalized.contains('entreg')) {
    return AppColors.greenOnline;
  }
  if (normalized.contains('espera') || normalized.contains('standby')) {
    return const Color(0xFFD9822B);
  }
  if (normalized.contains('cancel')) return Colors.redAccent;
  if (normalized.contains('process') || normalized.contains('progres')) {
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
