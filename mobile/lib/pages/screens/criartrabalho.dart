import 'package:material_ui/material_ui.dart';

import '../route_names.dart';
import '../services/admin_api.dart';
import '../services/auth_api.dart';

class CriarTrabalhoAdminPage extends StatefulWidget {
  const CriarTrabalhoAdminPage({super.key});

  @override
  State<CriarTrabalhoAdminPage> createState() => _CriarTrabalhoAdminPageState();
}

class _CriarTrabalhoAdminPageState extends State<CriarTrabalhoAdminPage> {
  static const List<int> _superiorDireito = [18, 17, 16, 15, 14, 13, 12, 11];
  static const List<int> _superiorEsquerdo = [21, 22, 23, 24, 25, 26, 27, 28];
  static const List<int> _inferiorDireito = [48, 47, 46, 45, 44, 43, 42, 41];
  static const List<int> _inferiorEsquerdo = [31, 32, 33, 34, 35, 36, 37, 38];
  static const List<int> _todosOsDentes = [
    ..._superiorDireito,
    ..._superiorEsquerdo,
    ..._inferiorDireito,
    ..._inferiorEsquerdo,
  ];

  // Controladores e Estados
  final AdminApi _api = AdminApi.instance;
  final TextEditingController _pacienteController = TextEditingController();
  final TextEditingController _materialController = TextEditingController();
  final TextEditingController _notasController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();

  int? _clienteSelecionado;
  String? _tipoTrabalhoSelecionado;
  String _fluxo = 'Digital'; // 'Físico' ou 'Digital'

  final List<AdminReferencia> _clientes = [];
  final List<AdminReferencia> _tiposTrabalho = [];
  final List<String> _materiaisList = [];
  final List<int> _dentesSelecionados = [];
  bool _aCarregarOpcoes = true;
  bool _aSubmeter = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregarOpcoes();
  }

  Future<void> _carregarOpcoes() async {
    try {
      final values = await Future.wait([
        _api.listarClientes(),
        _api.listarTiposTrabalho(),
      ]);
      if (!mounted) return;
      setState(() {
        _clientes
          ..clear()
          ..addAll(values[0]);
        _tiposTrabalho
          ..clear()
          ..addAll(values[1]);
        _clienteSelecionado = _clientes.isEmpty ? null : _clientes.first.id;
        _tipoTrabalhoSelecionado = _tiposTrabalho.isEmpty
            ? null
            : _tiposTrabalho.first.nome;
      });
    } on AuthApiException catch (error) {
      if (mounted) setState(() => _erro = error.message);
    } finally {
      if (mounted) setState(() => _aCarregarOpcoes = false);
    }
  }

  // Paleta de cores oficial
  static const Color bgDark = Color(0xFF0D0D0D);
  static const Color cardDark = Color(0xFF161618);
  static const Color borderDark = Color(0xFF262629);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF3D06B);
  static const Color textGrey = Color(0xFF8E8E93);

  @override
  void dispose() {
    _pacienteController.dispose();
    _materialController.dispose();
    _notasController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(),
                    if (_erro != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _erro!,
                        style: const TextStyle(
                          color: Color(0xFFE57373),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _buildPacienteField(),
                    const SizedBox(height: 16),
                    _buildMedicoDropdown(),
                    const SizedBox(height: 16),
                    _buildTipoTrabalhoDropdown(),
                    const SizedBox(height: 16),
                    _buildFluxoSelector(),
                    const SizedBox(height: 16),
                    _buildMateriaisSection(),
                    const SizedBox(height: 20),
                    _buildOdontogramaSection(),
                    const SizedBox(height: 20),
                    _buildDataConsultaField(),
                    const SizedBox(height: 16),
                    _buildNotasField(),
                    const SizedBox(height: 20),
                    _buildUploadCards(),
                    const SizedBox(height: 28),
                    _buildSubmeterButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  /// Cabeçalho fixo idêntico às outras páginas
  Widget _buildTopHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: bgDark,
        border: Border(bottom: BorderSide(color: borderDark, width: 1)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [goldLight, goldPrimary],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    tooltip: 'Voltar',
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.black,
                      size: 22,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: goldPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: goldPrimary.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text(
                    'ADMINISTRADOR',
                    style: TextStyle(
                      color: goldPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildHeaderIcon(
                  Icons.notifications_none_rounded,
                  false,
                  () =>
                      Navigator.of(context)
                          .pushNamed(AppRouteNames.adminNotificacoesPath),
                ),
                const SizedBox(width: 8),
                _buildHeaderIcon(Icons.logout_rounded, false, () {
                  AuthApi.currentSession = null;
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRouteNames.loginPath,
                    (route) => false,
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 13, color: textGrey),
                const SizedBox(width: 6),
                const Text(
                  'Sessão autorizada',
                  style: TextStyle(color: textGrey, fontSize: 11),
                ),
                const Spacer(),
                Text(
                  AuthApi.currentSession?.user.name ?? 'Administrador',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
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

  Widget _buildHeaderIcon(IconData icon, bool hasBadge, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: cardDark,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderDark),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: Colors.white70, size: 18),
            if (hasBadge)
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE53935),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      height: 72,
      decoration: const BoxDecoration(
        color: Color(0xFF111113),
        border: Border(top: BorderSide(color: borderDark, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.grid_view_rounded,
            'Resumo',
            () =>
                Navigator.of(context)
                    .pushReplacementNamed(AppRouteNames.adminPath),
          ),
          _buildNavItem(
            Icons.assignment_outlined,
            'Trabalhos',
            () =>
                Navigator.of(context)
                    .pushReplacementNamed(AppRouteNames.adminTrabalhosPath),
          ),
          _buildCreateNavItem(),
          _buildNavItem(
            Icons.person_outline_rounded,
            'Perfil',
            () =>
                Navigator.of(context)
                    .pushReplacementNamed(AppRouteNames.adminPerfilPath),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: textGrey, size: 22),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: textGrey, fontSize: 10)),
          const SizedBox(height: 3),
          Container(
            width: 14,
            height: 2,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateNavItem() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [goldLight, goldPrimary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Icon(Icons.add, color: Colors.black, size: 22),
        ),
        const SizedBox(height: 4),
        const Text('Criar', style: TextStyle(color: textGrey, fontSize: 10)),
      ],
    );
  }

  Widget _buildSectionTitle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'CRIAÇÃO ADMINISTRATIVA',
              style: TextStyle(
                color: goldPrimary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Dados clínicos',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Informação para avaliação pelo laboratório.',
              style: TextStyle(color: textGrey, fontSize: 12),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: cardDark,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderDark),
          ),
          child: const Text(
            'NOVO',
            style: TextStyle(
              color: goldPrimary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPacienteField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nome do paciente *',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _pacienteController,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            filled: true,
            fillColor: cardDark,
            hintText: 'Nome completo',
            hintStyle: TextStyle(
              color: textGrey.withValues(alpha: 0.5),
              fontSize: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: goldPrimary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMedicoDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cliente *',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderDark),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _clienteSelecionado,
              dropdownColor: cardDark,
              icon: const Icon(Icons.keyboard_arrow_down, color: textGrey),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              hint: Text(
                _aCarregarOpcoes
                    ? 'A carregar clientes…'
                    : 'Selecionar cliente',
                style: const TextStyle(color: textGrey),
              ),
              items: _clientes
                  .map(
                    (cliente) => DropdownMenuItem(
                      value: cliente.id,
                      child: Text(cliente.nome),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _clienteSelecionado = value),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTipoTrabalhoDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tipo de trabalho',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderDark),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _tipoTrabalhoSelecionado,
              dropdownColor: cardDark,
              icon: const Icon(Icons.keyboard_arrow_down, color: textGrey),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              hint: Text(
                _aCarregarOpcoes
                    ? 'A carregar tipos…'
                    : 'Selecionar tipo de trabalho',
                style: const TextStyle(color: textGrey),
              ),
              items: _tiposTrabalho
                  .map(
                    (tipo) => DropdownMenuItem(
                      value: tipo.nome,
                      child: Text(tipo.nome),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _tipoTrabalhoSelecionado = value),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFluxoSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fluxo',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _fluxo = 'Físico'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _fluxo == 'Físico' ? cardDark : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _fluxo == 'Físico' ? goldPrimary : borderDark,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Físico',
                      style: TextStyle(
                        color: _fluxo == 'Físico' ? goldPrimary : textGrey,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _fluxo = 'Digital'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _fluxo == 'Digital' ? cardDark : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _fluxo == 'Digital' ? goldPrimary : borderDark,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Digital',
                      style: TextStyle(
                        color: _fluxo == 'Digital' ? goldPrimary : textGrey,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMateriaisSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Materiais necessários (opcional)',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _materialController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: cardDark,
                  hintText: 'Escreva o material',
                  hintStyle: TextStyle(
                    color: textGrey.withValues(alpha: 0.5),
                    fontSize: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: borderDark),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: borderDark),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: () {
                if (_materialController.text.isNotEmpty) {
                  setState(() {
                    _materiaisList.add(_materialController.text);
                    _materialController.clear();
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: cardDark,
                side: const BorderSide(color: borderDark),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Adicionar',
                style: TextStyle(
                  color: goldPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        if (_materiaisList.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _materiaisList
                .map(
                  (material) => InputChip(
                    label: Text(material),
                    labelStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                    ),
                    backgroundColor: cardDark,
                    side: const BorderSide(color: borderDark),
                    onDeleted: () {
                      setState(() => _materiaisList.remove(material));
                    },
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildOdontogramaSection() {
    final selectedTeeth = _dentesSelecionados.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dentes envolvidos',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: selectedTeeth == 0
                    ? null
                    : () => setState(_dentesSelecionados.clear),
                style: TextButton.styleFrom(
                  foregroundColor: textGrey,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text('Limpar'),
              ),
            ],
          ),
          const Text(
            'Selecione os dentes aplicáveis (numeração FDI).',
            style: TextStyle(color: textGrey, fontSize: 12),
          ),
          const SizedBox(height: 16),
          _buildOdontogramArch(
            'Arcada superior',
            'Direita do paciente · Q1',
            _superiorDireito,
            'Esquerda do paciente · Q2',
            _superiorEsquerdo,
          ),
          const Divider(color: borderDark, height: 28),
          _buildOdontogramArch(
            'Arcada inferior',
            'Direita do paciente · Q4',
            _inferiorDireito,
            'Esquerda do paciente · Q3',
            _inferiorEsquerdo,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedTeeth == 0
                      ? 'Nenhum dente selecionado'
                      : '$selectedTeeth ${selectedTeeth == 1 ? 'dente selecionado' : 'dentes selecionados'}',
                  style: const TextStyle(color: textGrey, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: selectedTeeth == _todosOsDentes.length
                    ? null
                    : () => setState(() {
                        _dentesSelecionados
                          ..clear()
                          ..addAll(_todosOsDentes);
                      }),
                style: TextButton.styleFrom(
                  foregroundColor: goldPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text('Selecionar todos'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOdontogramArch(
    String title,
    String rightLabel,
    List<int> rightTeeth,
    String leftLabel,
    List<int> leftTeeth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: goldPrimary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 10),
        _buildToothQuadrant(rightLabel, rightTeeth),
        const SizedBox(height: 12),
        _buildToothQuadrant(leftLabel, leftTeeth),
      ],
    );
  }

  Widget _buildToothQuadrant(String label, List<int> teeth) {
    const spacing = 3.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: textGrey, fontSize: 10)),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            final toothWidth = ((constraints.maxWidth - spacing * 7) / 8).clamp(
              32.0,
              44.0,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var index = 0; index < teeth.length; index++) ...[
                    if (index > 0) const SizedBox(width: spacing),
                    SizedBox(
                      width: toothWidth,
                      height: 54,
                      child: _buildToothSelector(teeth[index]),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildToothSelector(int number) {
    final selected = _dentesSelecionados.contains(number);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Dente $number',
      child: InkWell(
        onTap: () {
          setState(() {
            if (!_dentesSelecionados.remove(number)) {
              _dentesSelecionados.add(number);
            }
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: selected ? goldPrimary.withValues(alpha: 0.1) : null,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? goldPrimary : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 18,
                height: 24,
                child: ClipPath(
                  clipper: const _BackofficeToothClipper(),
                  child: ColoredBox(
                    color: selected ? goldPrimary : const Color(0xFF68749A),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$number',
                style: TextStyle(
                  color: selected ? goldPrimary : textGrey,
                  fontSize: 9,
                  height: 1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataConsultaField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Data da próxima consulta',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _dataController,
          readOnly: true,
          onTap: _selecionarData,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            filled: true,
            fillColor: cardDark,
            hintText: 'Selecionar data',
            hintStyle: const TextStyle(color: textGrey, fontSize: 13),
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              color: textGrey,
              size: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selecionarData() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: DateTime(hoje.year, hoje.month, hoje.day),
      firstDate: DateTime(hoje.year, hoje.month, hoje.day),
      lastDate: DateTime(2100),
    );

    if (data != null) {
      _dataController.text =
          '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
    }
  }

  Widget _buildNotasField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notas adicionais',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notasController,
          minLines: 3,
          maxLines: 5,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            filled: true,
            fillColor: cardDark,
            hintText: 'Indicações ou observações clínicas',
            hintStyle: const TextStyle(color: textGrey, fontSize: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderDark),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ficheiros de apoio',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildUploadCard(
                Icons.add_photo_alternate_outlined,
                'Imagem',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadCard(Icons.attach_file, 'Outro ficheiro'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUploadCard(IconData icon, String label) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'O carregamento de ficheiros ainda não está disponível.',
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 82,
        decoration: BoxDecoration(
          color: cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderDark),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: goldPrimary),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: textGrey, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmeterButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: _aSubmeter ? null : _submeterTrabalho,
        style: ElevatedButton.styleFrom(
          backgroundColor: goldPrimary,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _aSubmeter
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.black,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'Submeter trabalho',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
      ),
    );
  }

  Future<void> _submeterTrabalho() async {
    if (_pacienteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Indica o nome do paciente antes de submeter.'),
        ),
      );
      return;
    }
    if (_clienteSelecionado == null || _tipoTrabalhoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleciona um cliente e um tipo válido.')),
      );
      return;
    }

    DateTime? dataConsulta;
    if (_dataController.text.isNotEmpty) {
      final values = _dataController.text.split('/');
      if (values.length != 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A data selecionada é inválida.')),
        );
        return;
      }
      dataConsulta = DateTime(
        int.parse(values[2]),
        int.parse(values[1]),
        int.parse(values[0]),
      );
    }

    setState(() {
      _aSubmeter = true;
      _erro = null;
    });
    final materiais = [..._materiaisList];
    final materialEscrito = _materialController.text.trim();
    if (materialEscrito.isNotEmpty &&
        !materiais.any(
          (material) => material.toLowerCase() == materialEscrito.toLowerCase(),
        )) {
      materiais.add(materialEscrito);
    }
    try {
      await _api.criarTrabalho(
        clienteId: _clienteSelecionado!,
        pacienteNome: _pacienteController.text.trim(),
        idade: null,
        sexo: 'outro',
        tipoTrabalho: _tipoTrabalhoSelecionado!,
        natureza: _fluxo,
        materiais: materiais,
        dentes: List.of(_dentesSelecionados),
        dataConsulta: dataConsulta,
        notas: _notasController.text.trim().isEmpty
            ? null
            : _notasController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trabalho criado com sucesso.')),
      );
      Navigator.of(context).pop(true);
    } on AuthApiException catch (error) {
      if (mounted) setState(() => _erro = error.message);
    } finally {
      if (mounted) setState(() => _aSubmeter = false);
    }
  }
}

class _BackofficeToothClipper extends CustomClipper<Path> {
  const _BackofficeToothClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(size.width * 0.22, 0)
      ..lineTo(size.width * 0.78, 0)
      ..lineTo(size.width, size.height * 0.24)
      ..lineTo(size.width * 0.86, size.height)
      ..lineTo(size.width * 0.58, size.height * 0.68)
      ..lineTo(size.width * 0.42, size.height * 0.68)
      ..lineTo(size.width * 0.14, size.height)
      ..lineTo(0, size.height * 0.24)
      ..close();
  }

  @override
  bool shouldReclip(covariant _BackofficeToothClipper oldClipper) => false;
}
