import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../services/colaborador_api.dart';
import '../theme/app_colors.dart';

enum ColaboradorSecao { trabalhos, historico, notas, notificacoes, perfil }

class NavegacaoInferiorColaborador extends StatelessWidget {
  const NavegacaoInferiorColaborador({
    super.key,
    required this.secaoAtual,
    this.api,
  });

  final ColaboradorSecao secaoAtual;
  final ColaboradorApi? api;

  static const _secoes = <ColaboradorSecao>[
    ColaboradorSecao.trabalhos,
    ColaboradorSecao.historico,
    ColaboradorSecao.notas,
    ColaboradorSecao.notificacoes,
    ColaboradorSecao.perfil,
  ];

  static const _rotas = <String>[
    AppRouteNames.collaboratorPath,
    AppRouteNames.collaboratorHistoryPath,
    AppRouteNames.collaboratorNotesPath,
    AppRouteNames.collaboratorNotificationsPath,
    AppRouteNames.collaboratorProfilePath,
  ];

  @override
  Widget build(BuildContext context) {
    final notificationApi = api ?? ColaboradorApi.instance;
    return SafeArea(
      top: false,
      child: ValueListenableBuilder<int>(
        valueListenable: notificationApi.notificacoesPorLer,
        builder: (context, porLer, _) => BottomNavigationBar(
          currentIndex: _secoes.indexOf(secaoAtual),
          onTap: (index) {
            if (index < 0 || index >= _rotas.length) return;
            if (index == _secoes.indexOf(secaoAtual) &&
                ModalRoute.of(context)?.settings.name == _rotas[index]) {
              return;
            }
            Navigator.of(context).pushNamedAndRemoveUntil(
              _rotas[index],
              (route) => route.settings.name == AppRouteNames.collaboratorPath,
            );
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.portalSurfaceDark,
          selectedItemColor: AppColors.portalGold,
          unselectedItemColor: AppColors.portalTextMuted,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          showUnselectedLabels: true,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.work_outline_rounded),
              activeIcon: Icon(Icons.work_rounded),
              label: 'Trabalhos',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              label: 'Histórico',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.note_alt_outlined),
              activeIcon: Icon(Icons.note_alt_rounded),
              label: 'Notas',
            ),
            BottomNavigationBarItem(
              icon: _IconoNotificacoes(porLer: porLer),
              activeIcon: _IconoNotificacoes(porLer: porLer, ativo: true),
              label: 'Notificações',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}

class _IconoNotificacoes extends StatelessWidget {
  const _IconoNotificacoes({required this.porLer, this.ativo = false});

  final int porLer;
  final bool ativo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(ativo ? Icons.notifications_rounded : Icons.notifications_none),
          if (porLer > 0)
            Positioned(
              top: 0,
              right: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.portalCyan,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  porLer > 9 ? '9+' : '$porLer',
                  style: const TextStyle(
                    color: AppColors.portalTextOnAccent,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
