import 'package:material_ui/material_ui.dart';

import 'cabecalho_colaborador.dart';
import 'navegacao_inferior_colaborador.dart';
import '../route_names.dart';
import '../services/auth_api.dart';
import '../theme/app_colors.dart';

class PerfilColaboradorPage extends StatelessWidget {
  const PerfilColaboradorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthApi.currentSession?.user;
    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.portalBgDark,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    color: AppColors.portalGold,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sessão não disponível',
                    style: TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Inicia sessão para consultar o teu perfil.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.portalTextMuted),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context)
                        .pushNamedAndRemoveUntil(
                          AppRouteNames.loginPath,
                          (route) => false,
                        ),
                    child: const Text('Ir para iniciar sessão'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final nome = user.name?.trim().isNotEmpty == true
        ? user.name!.trim()
        : user.email;
    final permissoes = user.permissions.map(_rotuloPermissao).toList()..sort();

    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Column(
          children: [
            const CabecalhoColaborador(tituloPagina: 'Perfil'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                children: [
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.portalSurfaceDark,
                            border: Border.all(
                              color: AppColors.portalCyan,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            _iniciais(nome),
                            style: const TextStyle(
                              color: AppColors.portalCyan,
                              fontSize: 25,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.portalRoleBackground,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'COLABORADOR',
                            style: TextStyle(
                              color: AppColors.portalCyan,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          nome,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.portalTextPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          user.email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.portalTextMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  _PerfilSecao(
                    titulo: 'Dados da conta',
                    child: Column(
                      children: [
                        _PerfilDado(
                          rotulo: 'NOME',
                          valor: nome,
                          icone: Icons.person_outline,
                        ),
                        const Divider(color: AppColors.portalBorderLight),
                        _PerfilDado(
                          rotulo: 'EMAIL',
                          valor: user.email,
                          icone: Icons.email_outlined,
                        ),
                        const Divider(color: AppColors.portalBorderLight),
                        _PerfilDado(
                          rotulo: 'PERFIL',
                          valor: 'Colaborador',
                          icone: Icons.badge_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _PerfilSecao(
                    titulo: 'Permissões ativas',
                    child: permissoes.isEmpty
                        ? const Text(
                            'Não existem permissões adicionais atribuídas.',
                            style: TextStyle(
                              color: AppColors.portalTextMuted,
                              fontSize: 12,
                            ),
                          )
                        : Column(
                            children: [
                              for (final permissao in permissoes)
                                _PermissaoLinha(texto: permissao),
                            ],
                          ),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: () {
                      AuthApi.currentSession = null;
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRouteNames.loginPath,
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Terminar sessão'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: BorderSide(
                        color: Colors.redAccent.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const NavegacaoInferiorColaborador(
        secaoAtual: ColaboradorSecao.perfil,
      ),
    );
  }
}

class _PerfilSecao extends StatelessWidget {
  const _PerfilSecao({required this.titulo, required this.child});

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
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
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

class _PerfilDado extends StatelessWidget {
  const _PerfilDado({
    required this.rotulo,
    required this.valor,
    required this.icone,
  });

  final String rotulo;
  final String valor;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icone, color: AppColors.portalCyan, size: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: const TextStyle(
                    color: AppColors.portalTextMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  valor,
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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

class _PermissaoLinha extends StatelessWidget {
  const _PermissaoLinha({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: AppColors.greenOnline,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: AppColors.portalTextPrimary,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _iniciais(String nome) {
  final partes = nome
      .trim()
      .split(RegExp(r'\s+'))
      .where((parte) => parte.isNotEmpty);
  final iniciais = partes.take(2).map((parte) => parte.substring(0, 1));
  return iniciais.join().toUpperCase();
}

String _rotuloPermissao(String codigo) {
  const rotulos = {
    'criar_trabalhos': 'Consultar e criar trabalhos',
    'gerir_trabalhos': 'Gerir trabalhos de todos os clientes',
    'historico_equipa': 'Consultar o histórico de toda a equipa',
    'gerir_clientes': 'Gerir clientes',
    'gerir_colaboradores': 'Gerir colaboradores',
    'aceitar_utilizadores': 'Aceitar novos utilizadores',
    'gerir_notificacoes': 'Gerir notificações administrativas',
    'gerir_administradores': 'Gerir administradores e permissões',
    'configurar_etapas': 'Configurar etapas de produção',
    'rececao_trabalhos': 'Aceder à receção de trabalhos',
  };
  return rotulos[codigo] ?? codigo.replaceAll('_', ' ');
}
