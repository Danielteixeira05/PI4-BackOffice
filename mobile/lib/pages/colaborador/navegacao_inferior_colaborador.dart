import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../theme/app_colors.dart';

enum ColaboradorSecao { trabalhos, historico, notas, perfil }

class NavegacaoInferiorColaborador extends StatelessWidget {
  const NavegacaoInferiorColaborador({super.key, required this.secaoAtual});

  final ColaboradorSecao secaoAtual;

  static const _secoes = [
    ColaboradorSecao.trabalhos,
    ColaboradorSecao.historico,
    ColaboradorSecao.notas,
    ColaboradorSecao.perfil,
  ];

  static const _rotas = [
    AppRouteNames.collaboratorPath,
    AppRouteNames.collaboratorHistoryPath,
    AppRouteNames.collaboratorNotesPath,
    AppRouteNames.collaboratorProfilePath,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BottomNavigationBar(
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
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.work_outline_rounded),
            activeIcon: Icon(Icons.work_rounded),
            label: 'Trabalhos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Histórico',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.note_alt_outlined),
            activeIcon: Icon(Icons.note_alt_rounded),
            label: 'Notas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
