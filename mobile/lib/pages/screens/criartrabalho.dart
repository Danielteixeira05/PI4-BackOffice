import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;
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
  // Controladores e Estados
  final AdminApi _api = AdminApi.instance;
  final TextEditingController _pacienteController = TextEditingController();
  final TextEditingController _materialController = TextEditingController();
  final TextEditingController _notasController = TextEditingController();
  final TextEditingController _dataController = TextEditingController();
  static const _tamanhoMaximoFicheiro = 25 * 1024 * 1024;
  static const _tamanhoMaximoTotal = 50 * 1024 * 1024;
  static const _maximoFicheiros = 5;

  int? _clienteSelecionado;
  String? _tipoTrabalhoSelecionado;
  String _fluxo = 'Digital'; // 'Físico' ou 'Digital'

  final List<AdminReferencia> _clientes = [];
  final List<AdminReferencia> _tiposTrabalho = [];
  final List<String> _materiaisList = [];
  final List<int> _dentesSelecionados = [];
  final List<AnexoTrabalhoAdmin> _ficheiros = [];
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
  static const Color cyanAccent = Color(0xFF1EC8C8);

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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            color: const Color(0xFF121214),
            child: const Text(
              'ESTGV  •  TECNOLOGIAS E DESIGN DE MULTIMÉDIA — PI4',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textGrey,
                fontSize: 9,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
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
    const arcadaSuperior = [
      18,
      17,
      16,
      15,
      14,
      13,
      12,
      11,
      21,
      22,
      23,
      24,
      25,
      26,
      27,
      28,
    ];
    const arcadaInferior = [
      38,
      37,
      36,
      35,
      34,
      33,
      32,
      31,
      41,
      42,
      43,
      44,
      45,
      46,
      47,
      48,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dentes envolvidos',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final rowWidth = constraints.maxWidth
                .clamp(640.0, 900.0)
                .toDouble();
            return Column(
              children: [
                _buildToothArchRow(
                  'Arcada superior',
                  arcadaSuperior,
                  superior: true,
                  width: rowWidth,
                ),
                const SizedBox(height: 24),
                _buildToothArchRow(
                  'Arcada inferior',
                  arcadaInferior,
                  superior: false,
                  width: rowWidth,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildToothArchRow(
    String label,
    List<int> teeth, {
    required bool superior,
    required double width,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            height: 64,
            child: Row(
              children: [
                for (var index = 0; index < teeth.length; index++)
                  Expanded(
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          (superior ? 1 : -1) *
                              (7.5 - (index - 7.5).abs()) *
                              1.5,
                        ),
                        child: _buildToothSelector(teeth[index]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToothSelector(int number) {
    final selected = _dentesSelecionados.contains(number);
    return ChoiceChip(
      label: Text('$number'),
      selected: selected,
      selectedColor: cyanAccent,
      backgroundColor: cardDark,
      side: BorderSide(color: selected ? cyanAccent : borderDark),
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontSize: 11,
      ),
      onSelected: (value) {
        setState(() {
          if (value) {
            _dentesSelecionados.add(number);
          } else {
            _dentesSelecionados.remove(number);
          }
        });
      },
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
      initialDate: hoje,
      firstDate: DateTime(hoje.year, hoje.month, hoje.day),
      lastDate: DateTime(2100),
    );

    if (data != null) {
      _dataController.text =
          '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
    }
  }

  Future<void> _selecionarFicheiros({required bool fotografias}) async {
    try {
      final resultado = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: fotografias
            ? ['jpg', 'jpeg', 'png', 'gif', 'webp']
            : ['pdf', 'stl', 'obj', 'ply', '3mf'],
      );
      if (resultado.isEmpty || !mounted) return;

      if (_ficheiros.length + resultado.length > _maximoFicheiros) {
        _mostrarMensagem('Podes anexar até $_maximoFicheiros ficheiros.');
        return;
      }

      final novosFicheiros = <AnexoTrabalhoAdmin>[];
      for (final ficheiro in resultado) {
        final bytes = await ficheiro.readAsBytes();
        if (bytes.length > _tamanhoMaximoFicheiro) {
          _mostrarMensagem('Cada ficheiro pode ter no máximo 25 MB.');
          return;
        }
        novosFicheiros.add(
          AnexoTrabalhoAdmin(nome: ficheiro.name, bytes: bytes),
        );
      }

      final tamanhoTotal = [
        ..._ficheiros.map((ficheiro) => ficheiro.bytes.length),
        ...novosFicheiros.map((ficheiro) => ficheiro.bytes.length),
      ].fold<int>(0, (total, tamanho) => total + tamanho);
      if (tamanhoTotal > _tamanhoMaximoTotal) {
        _mostrarMensagem(
          'O tamanho total dos ficheiros não pode exceder 50 MB.',
        );
        return;
      }
      if (!mounted) return;
      setState(() => _ficheiros.addAll(novosFicheiros));
    } on PlatformException catch (error) {
      if (mounted) {
        _mostrarMensagem(
          error.message ?? 'Não foi possível selecionar os ficheiros.',
        );
      }
    }
  }

  void _removerFicheiro(AnexoTrabalhoAdmin ficheiro) {
    setState(() => _ficheiros.remove(ficheiro));
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  String _formatarTamanho(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).ceil()} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
                'Fotografias',
                fotografias: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadCard(
                Icons.attach_file,
                'Ficheiros',
                fotografias: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Até 5 ficheiros, 25 MB por ficheiro e 50 MB no total.',
          style: TextStyle(color: textGrey, fontSize: 10),
        ),
        if (_ficheiros.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ficheiro in _ficheiros)
                InputChip(
                  avatar: Icon(
                    ficheiro.nome.toLowerCase().endsWith('.jpg') ||
                            ficheiro.nome.toLowerCase().endsWith('.jpeg') ||
                            ficheiro.nome.toLowerCase().endsWith('.png') ||
                            ficheiro.nome.toLowerCase().endsWith('.gif') ||
                            ficheiro.nome.toLowerCase().endsWith('.webp')
                        ? Icons.image_outlined
                        : Icons.insert_drive_file_outlined,
                    color: goldPrimary,
                    size: 18,
                  ),
                  label: SizedBox(
                    width: 200,
                    child: Text(
                      '${ficheiro.nome} · ${_formatarTamanho(ficheiro.bytes.length)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  deleteButtonTooltipMessage: 'Remover ${ficheiro.nome}',
                  onDeleted: _aSubmeter
                      ? null
                      : () => _removerFicheiro(ficheiro),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildUploadCard(
    IconData icon,
    String label, {
    required bool fotografias,
  }) {
    return InkWell(
      onTap: _aSubmeter
          ? null
          : () => _selecionarFicheiros(fotografias: fotografias),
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
      final hoje = DateTime.now();
      if (dataConsulta.isBefore(DateTime(hoje.year, hoje.month, hoje.day))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não é possível selecionar uma data no passado.'),
          ),
        );
        return;
      }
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
        ficheiros: List.of(_ficheiros),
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
