import 'package:material_ui/material_ui.dart';

import 'cabecalho_colaborador.dart';
import 'navegacao_inferior_colaborador.dart';
import '../services/auth_api.dart';
import '../services/cliente_api.dart' show Notificacao;
import '../services/colaborador_api.dart';
import '../theme/app_colors.dart';

class NotificacoesColaboradorPage extends StatefulWidget {
  const NotificacoesColaboradorPage({super.key, this.colaboradorApi});

  final ColaboradorApi? colaboradorApi;

  @override
  State<NotificacoesColaboradorPage> createState() =>
      _NotificacoesColaboradorPageState();
}

class _NotificacoesColaboradorPageState
    extends State<NotificacoesColaboradorPage> {
  late final ColaboradorApi _api =
      widget.colaboradorApi ?? ColaboradorApi.instance;

  bool _aCarregar = true;
  String? _erro;
  List<Notificacao> _notificacoes = const [];
  final Set<int> _aMarcar = {};

  int get _porLer => _notificacoes.where((item) => !item.lida).length;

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
      final items = await _api.listarNotificacoes();
      if (!mounted) return;
      // O backend já devolve a lista da mais recente para a mais antiga.
      setState(() => _notificacoes = items);
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() => _erro = _mensagemErro(error));
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _marcarComoLida(Notificacao notificacao) async {
    if (notificacao.lida || _aMarcar.contains(notificacao.id)) return;
    setState(() => _aMarcar.add(notificacao.id));
    try {
      await _api.marcarNotificacaoLida(notificacao.id);
      if (!mounted) return;
      setState(() {
        _notificacoes = [
          for (final item in _notificacoes)
            item.id == notificacao.id ? item.marcadaComoLida() : item,
        ];
      });
    } on AuthApiException catch (error) {
      _mostrarMensagem(_mensagemErro(error));
    } finally {
      if (mounted) setState(() => _aMarcar.remove(notificacao.id));
    }
  }

  String _mensagemErro(AuthApiException error) {
    return switch (error.statusCode) {
      401 => 'A sessão expirou. Inicia sessão novamente para consultar as notificações.',
      403 =>
        'A tua conta não tem autorização para consultar estas notificações.',
      404 => 'A notificação já não está disponível. Atualiza a lista.',
      _ => error.message,
    };
  }

  void _mostrarMensagem(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: AppColors.portalSurfaceDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(tituloPagina: 'Notificações'),
            Expanded(child: _conteudo()),
          ],
        ),
      ),
      bottomNavigationBar: NavegacaoInferiorColaborador(
        secaoAtual: ColaboradorSecao.notificacoes,
        api: _api,
      ),
    );
  }

  Widget _conteudo() {
    if (_aCarregar && _notificacoes.isEmpty && _erro == null) {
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
            'Notificações',
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Trabalhos disponíveis e atualizações das etapas.',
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
            _erroWidget()
          else if (_notificacoes.isEmpty)
            _vazio()
          else ...[
            Text(
              '$_porLer por ler · ${_notificacoes.length} '
              '${_notificacoes.length == 1 ? 'notificação' : 'notificações'}',
              style: const TextStyle(
                color: AppColors.portalTextMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            for (final notificacao in _notificacoes) ...[
              _NotificacaoColaboradorCard(
                notificacao: notificacao,
                aMarcar: _aMarcar.contains(notificacao.id),
                onMarcarComoLida: () => _marcarComoLida(notificacao),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  Widget _erroWidget() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Column(
        children: [
          Text(
            _erro!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.portalTextPrimary),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _carregar,
            icon: const Icon(Icons.refresh),
            label: const Text('Tentar novamente'),
            style: TextButton.styleFrom(foregroundColor: AppColors.portalGold),
          ),
        ],
      ),
    );
  }

  Widget _vazio() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            color: AppColors.portalGold,
            size: 34,
          ),
          SizedBox(height: 12),
          Text(
            'Sem notificações',
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'As atualizações dos trabalhos e etapas aparecem aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _NotificacaoColaboradorCard extends StatelessWidget {
  const _NotificacaoColaboradorCard({
    required this.notificacao,
    required this.aMarcar,
    required this.onMarcarComoLida,
  });

  final Notificacao notificacao;
  final bool aMarcar;
  final VoidCallback onMarcarComoLida;

  @override
  Widget build(BuildContext context) {
    final lida = notificacao.lida;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: lida
              ? AppColors.portalBorderLight
              : AppColors.portalCyan.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                lida
                    ? Icons.notifications_outlined
                    : Icons.notifications_active_outlined,
                color: lida ? AppColors.portalTextMuted : AppColors.portalCyan,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notificacao.titulo,
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (!lida)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.portalCyan,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            notificacao.conteudo,
            style: const TextStyle(
              color: AppColors.portalTextSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (notificacao.trabalhoId != null)
                _EtiquetaNotificacao(
                  texto: 'Trabalho #${notificacao.trabalhoId}',
                  icone: Icons.work_outline_rounded,
                ),
              _EtiquetaNotificacao(
                texto: _formatarData(notificacao.criadaEm),
                icone: Icons.schedule_rounded,
              ),
              if (lida)
                const _EtiquetaNotificacao(
                  texto: 'Lida',
                  icone: Icons.done_rounded,
                )
              else
                TextButton.icon(
                  onPressed: aMarcar ? null : onMarcarComoLida,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.portalCyan,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: aMarcar
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.portalCyan,
                          ),
                        )
                      : const Icon(Icons.done, size: 17),
                  label: const Text('Marcar como lida'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EtiquetaNotificacao extends StatelessWidget {
  const _EtiquetaNotificacao({required this.texto, required this.icone});

  final String texto;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.portalBgDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: AppColors.portalTextMuted, size: 14),
          const SizedBox(width: 5),
          Text(
            texto,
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

String _formatarData(DateTime? date) {
  if (date == null) return 'Data indisponível';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
