import 'package:material_ui/material_ui.dart';

import 'navegacao_inferior_colaborador.dart';
import 'cabecalho_colaborador.dart';
import '../route_names.dart';
import '../services/auth_api.dart';
import '../services/colaborador_api.dart';
import '../theme/app_colors.dart';

class NotasColaboradorPage extends StatefulWidget {
  const NotasColaboradorPage({super.key, this.colaboradorApi});

  final ColaboradorApi? colaboradorApi;

  @override
  State<NotasColaboradorPage> createState() => _NotasColaboradorPageState();
}

class _NotasColaboradorPageState extends State<NotasColaboradorPage> {
  late final ColaboradorApi _api =
      widget.colaboradorApi ?? ColaboradorApi.instance;

  bool _aCarregar = true;
  String? _erro;
  List<_NotaTrabalho> _notas = const [];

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
      final concluidos = await _api.listarTrabalhosRealizados();
      final porId = <int, ColaboradorTrabalho>{
        for (final trabalho in [...trabalhos, ...concluidos])
          trabalho.id: trabalho,
      };

      final notas = <_NotaTrabalho>[];
      for (final trabalho in porId.values) {
        try {
          final execucao = await _api.obterExecucao(trabalho.id);
          for (final nota in execucao.notas) {
            notas.add(_NotaTrabalho(trabalho: trabalho, nota: nota));
          }
        } on AuthApiException {
          // Ignorar trabalhos que deixaram de estar acessíveis durante a carga.
        }
      }
      notas.sort((a, b) {
        final aData = a.nota.criadaEm;
        final bData = b.nota.criadaEm;
        if (aData == null && bData == null) return 0;
        if (aData == null) return 1;
        if (bData == null) return -1;
        return bData.compareTo(aData);
      });

      if (!mounted) return;
      setState(() => _notas = notas);
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() => _erro = error.message);
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  void _abrirTrabalho(int trabalhoId) {
    Navigator.of(context).pushNamed(
      AppRouteNames.collaboratorWorkDetailPath,
      arguments: trabalhoId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(tituloPagina: 'Notas'),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
      bottomNavigationBar: NavegacaoInferiorColaborador(
        secaoAtual: ColaboradorSecao.notas,
        api: _api,
      ),
    );
  }

  Widget _buildContent() {
    if (_aCarregar && _notas.isEmpty && _erro == null) {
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
            'COMUNICAÇÃO',
            style: TextStyle(
              color: AppColors.portalGold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Notas dos trabalhos',
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Consulte notas internas e partilhadas com os clientes.',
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
          else if (_notas.isEmpty)
            _buildEmpty()
          else ...[
            Text(
              '${_notas.length} ${_notas.length == 1 ? 'nota' : 'notas'}',
              style: const TextStyle(
                color: AppColors.portalTextMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            for (final item in _notas) ...[
              _NotaCard(
                item: item,
                onTap: () => _abrirTrabalho(item.trabalho.id),
              ),
              const SizedBox(height: 12),
            ],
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
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 34),
          const SizedBox(height: 12),
          const Text(
            'Não foi possível carregar as notas',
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

  Widget _buildEmpty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: const Column(
        children: [
          Icon(Icons.note_alt_outlined, color: AppColors.portalGold, size: 34),
          SizedBox(height: 12),
          Text(
            'Ainda não existem notas',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'As notas dos trabalhos aparecerão aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _NotaTrabalho {
  const _NotaTrabalho({required this.trabalho, required this.nota});

  final ColaboradorTrabalho trabalho;
  final ColaboradorNota nota;
}

class _NotaCard extends StatelessWidget {
  const _NotaCard({required this.item, required this.onTap});

  final _NotaTrabalho item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = item.nota.criadaEm;
    final dataTexto = data == null
        ? 'Data indisponível'
        : _formatarDataHora(data);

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${item.trabalho.id} · ${item.trabalho.paciente}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.portalGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (item.nota.visivelCliente
                                ? AppColors.portalCyan
                                : AppColors.portalTextMuted)
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          (item.nota.visivelCliente
                                  ? AppColors.portalCyan
                                  : AppColors.portalTextMuted)
                              .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    item.nota.visivelCliente ? 'PARTILHADA' : 'INTERNA',
                    style: TextStyle(
                      color: item.nota.visivelCliente
                          ? AppColors.portalCyan
                          : AppColors.portalTextMuted,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.nota.conteudo,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              [
                if (item.nota.autor != null) item.nota.autor!,
                dataTexto,
              ].join(' · '),
              style: const TextStyle(
                color: AppColors.portalTextMuted,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatarDataHora(DateTime date) {
  final local = date.toLocal();
  final data =
      '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
  final hora =
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
  return '$data às $hora';
}
