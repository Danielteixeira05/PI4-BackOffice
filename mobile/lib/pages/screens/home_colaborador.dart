import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../services/auth_api.dart';
import '../theme/app_colors.dart';

class HomeColaboradorPage extends StatelessWidget {
  const HomeColaboradorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthApi.currentSession?.user;
    final displayName = user?.name ?? user?.email ?? 'Colaborador';

    return Scaffold(
      backgroundColor: AppColors.portalBgDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'CD',
                      style: TextStyle(
                        color: AppColors.bgDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'CATARINA DOMINGOS',
                      style: TextStyle(
                        color: AppColors.portalTextPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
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
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              const Text(
                'DASHBOARD',
                style: TextStyle(
                  color: AppColors.portalGold,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Bem-vindo, $displayName',
                style: const TextStyle(
                  color: AppColors.portalTextPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Esta é a área de trabalho do laboratório para colaboradores.',
                style: TextStyle(
                  color: AppColors.portalDescriptionText,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.portalSurfaceDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.portalBorderSubtle),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.view_in_ar_outlined,
                      color: AppColors.portalGold,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Área do colaborador',
                            style: TextStyle(
                              color: AppColors.portalTextPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'As páginas de trabalhos e ferramentas da equipa '
                            'serão adicionadas aqui.',
                            style: TextStyle(
                              color: AppColors.portalDescriptionText,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    AuthApi.currentSession = null;
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRouteNames.loginPath,
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Terminar sessão'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.portalGold,
                    side: const BorderSide(color: AppColors.portalGold),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
