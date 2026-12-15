import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../screens/perfil.dart';
import '../services/auth_api.dart';
import '../services/cliente_api.dart';
import '../theme/app_colors.dart';
import 'cliente_widgets.dart';

class DetalhePedidoPage extends StatefulWidget {
  const DetalhePedidoPage({
    super.key,
    required this.trabalhoId,
    this.clienteApi,
  });

  final int trabalhoId;
  final ClienteApi? clienteApi;

  @override
  State<DetalhePedidoPage> createState() => _DetalhePedidoPageState();
}

class _DetalhePedidoPageState extends State<DetalhePedidoPage> {
  static const _limiteFicheiroBytes = 25 * 1024 * 1024;

  late final ClienteApi _api = widget.clienteApi ?? ClienteApi.instance;
  final _respostaController = TextEditingController();

  bool _aCarregar = true;
  bool _aCarregarPartilhado = true;
  bool _aEnviarMensagem = false;
  bool _aEnviarFicheiro = false;
  String? _erro;
  String? _erroPartilhado;
  String? _erroMensagens;
  Trabalho? _trabalho;
  ConteudoPartilhado? _conteudoPartilhado;
  List<MensagemPortal> _mensagens = const [];
  int? _ficheiroEmTransferencia;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _respostaController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _aCarregar = true;
      _aCarregarPartilhado = true;
      _erro = null;
      _erroPartilhado = null;
      _erroMensagens = null;
    });
    try {
      final trabalho = await _api.obterTrabalho(widget.trabalhoId);
      if (!mounted) return;
      setState(() => _trabalho = trabalho);

      try {
        final conteudo = await _api.obterConteudoPartilhado(widget.trabalhoId);
        if (!mounted) return;
        setState(() => _conteudoPartilhado = conteudo);
      } on AuthApiException catch (error) {
        if (!mounted) return;
        setState(() => _erroPartilhado = error.message);
      }

      try {
        final mensagens = await _api.listarMensagens();
        if (!mounted) return;
        setState(() {
          _mensagens = mensagens
              .where((mensagem) => mensagem.trabalhoId == widget.trabalhoId)
              .toList();
        });
      } on AuthApiException catch (error) {
        if (!mounted) return;
        setState(() => _erroMensagens = error.message);
      }
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() => _erro = error.message);
    } finally {
      if (mounted) {
        setState(() {
          _aCarregar = false;
          _aCarregarPartilhado = false;
        });
      }
    }
  }

  Future<void> _enviarMensagem() async {
    final conteudo = _respostaController.text.trim();
    if (conteudo.isEmpty) {
      _mostrarMensagem('Escreve uma mensagem antes de enviar.');
      return;
    }
    if (_aEnviarMensagem) return;

    setState(() => _aEnviarMensagem = true);
    try {
      final mensagem = await _api.enviarMensagemCliente(
        trabalhoId: widget.trabalhoId,
        conteudo: conteudo,
      );
      if (!mounted) return;
      setState(() {
        _mensagens = [..._mensagens, mensagem];
        _respostaController.clear();
      });
      _mostrarMensagem('Mensagem enviada ao laboratório.');
    } on AuthApiException catch (error) {
      if (mounted) _mostrarMensagem(error.message);
    } finally {
      if (mounted) setState(() => _aEnviarMensagem = false);
    }
  }

  Future<void> _enviarFicheiro({required bool fotografia}) async {
    if (_aEnviarFicheiro) return;
    setState(() => _aEnviarFicheiro = true);
    try {
      final ficheiro = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: fotografia
            ? ['jpg', 'jpeg', 'png', 'gif', 'webp']
            : ['stl'],
      );
      if (ficheiro == null || !mounted) return;

      final tamanho = await ficheiro.length();
      if (tamanho == null) {
        _mostrarMensagem('Não foi possível determinar o tamanho do ficheiro.');
        return;
      }
      if (tamanho > _limiteFicheiroBytes) {
        _mostrarMensagem('Cada ficheiro pode ter no máximo 25 MB.');
        return;
      }

      final bytes = await ficheiro.readAsBytes();
      if (bytes.length > _limiteFicheiroBytes) {
        _mostrarMensagem('Cada ficheiro pode ter no máximo 25 MB.');
        return;
      }
      await _api.enviarFicheiroTrabalho(
        widget.trabalhoId,
        AnexoPedido(nome: ficheiro.name, bytes: bytes),
      );
      if (!mounted) return;
      _mostrarMensagem('Ficheiro enviado para o laboratório.');
      await _carregar();
    } on PlatformException catch (error) {
      if (mounted) {
        _mostrarMensagem(
          error.message ?? 'Não foi possível selecionar o ficheiro.',
        );
      }
    } on AuthApiException catch (error) {
      if (mounted) _mostrarMensagem(error.message);
    } finally {
      if (mounted) setState(() => _aEnviarFicheiro = false);
    }
  }

  Future<void> _guardarFicheiro(FicheiroPartilhado ficheiro) async {
    setState(() => _ficheiroEmTransferencia = ficheiro.id);
    try {
      final bytes = await _api.transferirFicheiro(
        widget.trabalhoId,
        ficheiro.id,
      );
      final extensionIndex = ficheiro.nome.lastIndexOf('.');
      final extension = extensionIndex < 0
          ? ''
          : ficheiro.nome.substring(extensionIndex + 1);
      final name = extensionIndex < 0
          ? ficheiro.nome
          : ficheiro.nome.substring(0, extensionIndex);
      final savedPath = await FileSaver.instance.saveAs(
        name: name,
        bytes: bytes,
        fileExtension: extension,
        mimeType: MimeType.custom,
        customMimeType: ficheiro.tipoMime,
        dialogTitle: 'Guardar ficheiro partilhado',
      );
      if (!mounted) return;
      _mostrarMensagem(
        savedPath == null
            ? 'A transferência foi cancelada.'
            : 'Ficheiro guardado com sucesso.',
      );
    } on AuthApiException catch (error) {
      if (mounted) _mostrarMensagem(error.message);
    } on Exception catch (error) {
      if (mounted) {
        _mostrarMensagem('Não foi possível guardar o ficheiro: $error');
      }
    } finally {
      if (mounted) setState(() => _ficheiroEmTransferencia = null);
    }
  }

  void _selecionarNavegacao(int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRouteNames.clientPath, (route) => false);
      case 1:
        Navigator.of(context).pushNamed(AppRouteNames.clientNovoPedidoPath);
      case 2:
        Navigator.of(context)
            .pushReplacementNamed(AppRouteNames.clientPedidosPath);
      case 3:
        Navigator.of(context).pushNamed(AppRouteNames.clientNotificacoesPath);
      case 4:
        _abrirPerfil();
      default:
        return;
    }
  }

  Future<void> _abrirPerfil() async {
    try {
      final perfil = await _api.obterPerfil();
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PerfilScreen(
            nome: perfil.nome,
            roleBadge: 'CLIENTE',
            subtitulo: 'Portal da clínica',
            email: perfil.email ?? AuthApi.currentSession?.user.email ?? '',
            contacto: perfil.telefone ?? '—',
            identificador: perfil.nif ?? '—',
            iniciais: _iniciais(perfil.nome),
            corTema: AppColors.cyanAccent,
          ),
        ),
      );
    } on AuthApiException catch (error) {
      if (mounted) _mostrarMensagem(error.message);
    }
  }

  void _terminarSessao() {
    AuthApi.currentSession = null;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRouteNames.loginPath, (route) => false);
  }

  String get _nomeCliente {
    final user = AuthApi.currentSession?.user;
    return user?.name ?? user?.email ?? 'Cliente';
  }

  static String _iniciais(String nome) {
    final partes = nome
        .trim()
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty);
    return partes.take(2).map((parte) => parte[0]).join().toUpperCase();
  }

  String _codigoTrabalho(Trabalho trabalho) {
    final ano = trabalho.criadoEm?.year ?? DateTime.now().year;
    return '#PT-$ano-${trabalho.encomenda ?? trabalho.id}';
  }

  String _formatarData(DateTime? data) {
    if (data == null) return '—';
    final local = data.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  String _descricaoEstado(String estado) {
    final valor = estado.toLowerCase();
    if (valor.contains('avalia')) {
      return 'O pedido aguarda avaliação pelo laboratório.';
    }
    if (valor.contains('conclu') || valor.contains('entreg')) {
      return 'O trabalho foi concluído pelo laboratório.';
    }
    if (valor.contains('cancel') || valor.contains('rejeit')) {
      return 'Este pedido foi cancelado.';
    }
    if (valor.contains('espera') || valor.contains('standby')) {
      return 'A produção está temporariamente em espera.';
    }
    return 'O pedido encontra-se em processamento no laboratório.';
  }

  String _capitalizar(String texto) {
    final minusculas = texto.toLowerCase();
    if (minusculas.isEmpty) return minusculas;
    return '${minusculas[0].toUpperCase()}${minusculas.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            ClienteCabecalhoPortal(
              nomeCliente: _nomeCliente,
              notificacoesPorLer: 0,
              onAbrirNotificacoes: () =>
                  Navigator.of(context)
                      .pushNamed(AppRouteNames.clientNotificacoesPath),
              onTerminarSessao: _terminarSessao,
            ),
            Expanded(child: _buildConteudo()),
          ],
        ),
      ),
      bottomNavigationBar: ClienteNavegacaoInferior(
        currentIndex: 2,
        onTap: _selecionarNavegacao,
      ),
    );
  }

  Widget _buildConteudo() {
    final trabalho = _trabalho;
    return RefreshIndicator(
      color: AppColors.portalGold,
      backgroundColor: AppColors.portalSurfaceDark,
      onRefresh: _carregar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (_aCarregar && trabalho == null)
            const Padding(
              padding: EdgeInsets.only(top: 100),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.portalGold),
              ),
            )
          else if (_erro != null)
            ClienteErro(mensagem: _erro!, onTentarDeNovo: _carregar)
          else if (trabalho != null) ...[
            _buildVoltarAosPedidos(),
            const SizedBox(height: 18),
            _buildCabecalhoTrabalho(trabalho),
            const SizedBox(height: 18),
            _buildEstadoProducao(trabalho),
            const SizedBox(height: 10),
            _buildResumo(trabalho),
            const SizedBox(height: 24),
            _buildConteudoPartilhado(),
            const SizedBox(height: 22),
            _buildCarregamentoAnexos(),
            const SizedBox(height: 20),
            _buildResposta(),
          ],
        ],
      ),
    );
  }

  Widget _buildVoltarAosPedidos() {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .pushReplacementNamed(AppRouteNames.clientPedidosPath),
        borderRadius: BorderRadius.circular(8),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_back, size: 15, color: AppColors.portalGold),
              SizedBox(width: 6),
              Text(
                'Voltar aos pedidos',
                style: TextStyle(
                  color: AppColors.portalGold,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCabecalhoTrabalho(Trabalho trabalho) {
    final subtitulo = [
      trabalho.tipoTrabalhoNome,
      if (trabalho.natureza != null && trabalho.natureza!.isNotEmpty)
        trabalho.natureza!,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _codigoTrabalho(trabalho),
          style: const TextStyle(
            color: AppColors.portalGold,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trabalho.pacienteNome,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: AppColors.portalTextMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(child: EtiquetaEstado(estado: trabalho.estado)),
          ],
        ),
      ],
    );
  }

  Widget _buildEstadoProducao(Trabalho trabalho) {
    final estado = EstadoInfo.de(trabalho.estado);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF10191A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.portalCyan.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.portalCyan.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.hexagon_outlined, color: estado.cor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ESTADO ATUAL',
                  style: TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _capitalizar(estado.texto),
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _descricaoEstado(trabalho.estado),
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

  Widget _buildResumo(Trabalho trabalho) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Column(
        children: [
          _linhaResumo(
            _campoResumo('MÉDICO', trabalho.medicoResponsavel ?? '—'),
            _campoResumo(
              'CONSULTA',
              _formatarData(trabalho.dataProximaConsulta),
            ),
          ),
          const Divider(height: 1, color: AppColors.portalBorderLight),
          _linhaResumo(
            _campoResumo(
              'DENTES',
              trabalho.dentes.isEmpty ? '—' : trabalho.dentes.join(', '),
            ),
            _campoResumo(
              'MATERIAIS',
              trabalho.materiais.isEmpty ? '—' : trabalho.materiais.join(', '),
            ),
          ),
        ],
      ),
    );
  }

  Widget _linhaResumo(Widget esquerda, Widget direita) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: esquerda),
          Container(width: 1, color: AppColors.portalBorderLight),
          Expanded(child: direita),
        ],
      ),
    );
  }

  Widget _campoResumo(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 9,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.portalTextPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConteudoPartilhado() {
    final conteudo = _conteudoPartilhado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Informação partilhada',
          style: TextStyle(
            color: AppColors.portalTextPrimary,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (_aCarregarPartilhado)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(color: AppColors.portalGold),
            ),
          )
        else if (_erroPartilhado != null)
          Text(
            _erroPartilhado!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 12),
          )
        else ...[
          if (conteudo == null || conteudo.notas.isEmpty)
            _buildNotasVazias()
          else
            for (final nota in conteudo.notas) ...[
              _buildNotaPartilhada(nota),
              const SizedBox(height: 8),
            ],
          for (final ficheiro in conteudo?.ficheiros ?? const [])
            _buildFicheiroPartilhado(ficheiro),
        ],
        if (_erroMensagens != null) ...[
          const SizedBox(height: 8),
          Text(
            _erroMensagens!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 12),
          ),
        ] else if (_mensagens.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final mensagem in _mensagens) ...[
            _buildMensagem(mensagem),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildNotasVazias() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.chat_bubble_outline,
              color: AppColors.portalTextMuted,
              size: 22,
            ),
            SizedBox(height: 8),
            Text(
              'Sem notas disponíveis',
              style: TextStyle(color: AppColors.portalTextMuted, fontSize: 12),
            ),
            SizedBox(height: 3),
            Text(
              'As novas notas aparecerão aqui.',
              style: TextStyle(color: AppColors.portalTextMuted, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotaPartilhada(NotaPartilhada nota) {
    return _cartaoPartilhado(
      icone: Icons.chat_bubble_outline,
      titulo: nota.conteudo,
      detalhe: [
        nota.autor,
        nota.criadaEm == null ? null : formatarDataHora(nota.criadaEm),
      ].whereType<String>().join(' · '),
    );
  }

  Widget _buildFicheiroPartilhado(FicheiroPartilhado ficheiro) {
    final aTransferir = _ficheiroEmTransferencia == ficheiro.id;
    final fotografia = ficheiro.categoria == 'fotografia';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _cartaoPartilhado(
        icone: fotografia
            ? Icons.photo_camera_outlined
            : Icons.description_outlined,
        titulo: ficheiro.nome,
        detalhe: [
          fotografia ? 'Fotografia' : 'Ficheiro digital',
          _formatarTamanho(ficheiro.tamanhoBytes),
          if (ficheiro.enviadoEm != null) formatarData(ficheiro.enviadoEm),
        ].join(' · '),
        acao: TextButton.icon(
          onPressed: _ficheiroEmTransferencia == null
              ? () => _guardarFicheiro(ficheiro)
              : null,
          icon: aTransferir
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.portalCyan,
                  ),
                )
              : const Icon(Icons.download_outlined, size: 16),
          label: Text(aTransferir ? 'A guardar' : 'Guardar'),
          style: TextButton.styleFrom(foregroundColor: AppColors.portalCyan),
        ),
      ),
    );
  }

  Widget _buildMensagem(MensagemPortal mensagem) {
    final minha = mensagem.remetenteId == AuthApi.currentSession?.user.id;
    return Align(
      alignment: minha ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: minha ? const Color(0xFF18272A) : AppColors.portalSurfaceDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: minha
                ? AppColors.portalCyan.withValues(alpha: 0.35)
                : AppColors.portalBorderLight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              minha ? 'Tu' : 'Laboratório',
              style: const TextStyle(
                color: AppColors.portalCyan,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              mensagem.conteudo,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 12,
              ),
            ),
            if (mensagem.enviadaEm != null) ...[
              const SizedBox(height: 5),
              Text(
                formatarDataHora(mensagem.enviadaEm),
                style: const TextStyle(
                  color: AppColors.portalTextMuted,
                  fontSize: 9,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cartaoPartilhado({
    required IconData icone,
    required String titulo,
    required String detalhe,
    Widget? acao,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.portalSurfaceDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.portalBorderLight),
      ),
      child: Row(
        children: [
          Icon(icone, color: AppColors.portalCyan, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detalhe,
                  style: const TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          if (acao != null) ...[const SizedBox(width: 4), acao],
        ],
      ),
    );
  }

  Widget _buildCarregamentoAnexos() {
    return Row(
      children: [
        Expanded(
          child: _AcaoAnexo(
            icone: Icons.photo_camera_outlined,
            titulo: 'Enviar fotografia',
            detalhe: 'Selecionar imagem',
            aCarregar: _aEnviarFicheiro,
            onTap: () => _enviarFicheiro(fotografia: true),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _AcaoAnexo(
            icone: Icons.insert_drive_file_outlined,
            titulo: 'Enviar STL',
            detalhe: 'Ficheiro digital',
            aCarregar: _aEnviarFicheiro,
            onTap: () => _enviarFicheiro(fotografia: false),
          ),
        ),
      ],
    );
  }

  Widget _buildResposta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Responder ao laboratório',
          style: TextStyle(
            color: AppColors.portalTextPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _respostaController,
          minLines: 3,
          maxLines: 4,
          maxLength: 10000,
          style: const TextStyle(
            color: AppColors.portalTextPrimary,
            fontSize: 12,
          ),
          decoration: InputDecoration(
            hintText: 'Escreve uma nota partilhada...',
            hintStyle: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 11,
            ),
            counterStyle: const TextStyle(
              color: AppColors.portalTextMuted,
              fontSize: 9,
            ),
            counterText: '',
            filled: true,
            fillColor: AppColors.portalSurfaceDark,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.portalBorderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.portalBorderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.portalGold),
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _aEnviarMensagem ? null : _enviarMensagem,
          icon: _aEnviarMensagem
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.portalTextOnAccent,
                  ),
                )
              : const Icon(Icons.chat_bubble_outline, size: 16),
          label: Text(_aEnviarMensagem ? 'A enviar...' : 'Enviar nota'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.portalGold,
            foregroundColor: AppColors.portalTextOnAccent,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  String _formatarTamanho(int? bytes) {
    if (bytes == null || bytes < 0) return 'Tamanho indisponível';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: AppColors.portalSurfaceDark,
      ),
    );
  }
}

class _AcaoAnexo extends StatelessWidget {
  const _AcaoAnexo({
    required this.icone,
    required this.titulo,
    required this.detalhe,
    required this.aCarregar,
    required this.onTap,
  });

  final IconData icone;
  final String titulo;
  final String detalhe;
  final bool aCarregar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aCarregar ? null : onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.portalSurfaceDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.portalBorderLight),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            aCarregar
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.portalGold,
                    ),
                  )
                : Icon(icone, color: AppColors.portalGold, size: 18),
            const SizedBox(height: 5),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              detalhe,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.portalTextMuted,
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
