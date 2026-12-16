import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../services/auth_api.dart';
import '../theme/app_colors.dart';

class CabecalhoColaborador extends StatelessWidget {
  const CabecalhoColaborador({super.key, this.tituloPagina});

  final String? tituloPagina;

  @override
  Widget build(BuildContext context) {
    final user = AuthApi.currentSession?.user;
    final nome = user?.name?.trim().isNotEmpty == true
        ? user!.name!.trim()
        : user?.email ?? 'Colaborador';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.portalBgDark,
        border: Border(bottom: BorderSide(color: AppColors.portalBorderSubtle)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/LOGOTIPO PRÓTESE DENTÁRIA ICONE SEM FUNDO.png',
                width: 42,
                height: 42,
                fit: BoxFit.contain,
                semanticLabel: 'Logótipo do laboratório',
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'CATARINA DOMINGOS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.portalRoleBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'COLABORADOR',
                  style: TextStyle(
                    color: AppColors.portalCyan,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Terminar sessão',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  AuthApi.currentSession = null;
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRouteNames.loginPath,
                    (route) => false,
                  );
                },
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.portalTextMuted,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Icon(
                Icons.lock_outline,
                size: 13,
                color: AppColors.portalTextMuted,
              ),
              const SizedBox(width: 6),
              const Text(
                'Sessão autorizada',
                style: TextStyle(
                  color: AppColors.portalTextMuted,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppColors.portalTextPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (tituloPagina != null) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tituloPagina!,
                    style: const TextStyle(
                      color: AppColors.portalTextPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
