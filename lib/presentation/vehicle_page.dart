part of '../main.dart';

class PaginaVeiculo extends StatefulWidget {
  final bool connected;
  final String brand;
  final String model;
  final String year;
  final bool isDarkMode;
  final bool isRecording;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback? onConnect;

  /// Conexão pelo cabo USB (só no Android). Nula esconde o botão.
  final VoidCallback? onConnectUsb;
  final bool viaUsb;
  final bool isConnecting;
  final String? deviceName;
  final VoidCallback? onToggleRecording;
  final void Function(String brand, String model, String year) onVehicleChanged;
  final LimitesAlerta limites;
  final ValueChanged<LimitesAlerta>? onLimitesChanged;
  final Future<List<CodigoFalha>> Function()? onLerDtcs;

  const PaginaVeiculo({
    super.key,
    required this.connected,
    required this.brand,
    required this.model,
    required this.year,
    required this.isDarkMode,
    this.isRecording = false,
    required this.onThemeChanged,
    required this.onConnect,
    this.onConnectUsb,
    this.viaUsb = false,
    this.isConnecting = false,
    this.deviceName,
    this.onToggleRecording,
    required this.onVehicleChanged,
    this.limites = const LimitesAlerta(),
    this.onLimitesChanged,
    this.onLerDtcs,
  });

  @override
  State<PaginaVeiculo> createState() => _PaginaVeiculoState();
}

/// Catálogo de modelos e versões exibidos na configuração.
const Map<String, List<String>> catalogoVeiculos = {
  'Fastback': ['Audace', 'Impétus', 'Limited', 'Abarth'],
  'Pulse': ['Drive', 'Audace', 'Impétus', 'Abarth'],
  'Toro': ['Endurance', 'Freedom', 'Volcano', 'Ultra'],
  'Compass': ['Sport', 'Longitude', 'Limited', 'Série S'],
};

List<String> get anosDisponiveis => [
  for (var y = DateTime.now().year + 1; y >= 2020; y--) '$y',
];

List<String> _comValorAtual(List<String> items, String value) =>
    items.contains(value) ? items : [value, ...items];

class _PaginaVeiculoState extends State<PaginaVeiculo> {
  /*
  Copia o registro técnico das últimas conexões com o ESP32, para mandar
  por mensagem quando a conexão falha longe do computador.
  */
  Future<void> _copiarDiagnostico() async {
    final texto = DiagnosticoConexao.instancia.texto(
      plataforma: kIsWeb
          ? 'Plataforma: web'
          : 'Plataforma: ${defaultTargetPlatform.name}',
    );
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    mostrarAviso(
      context,
      'Diagnóstico copiado. Cole numa mensagem para enviar.',
      tipo: TipoAviso.sucesso,
    );
  }

  bool _lendoDtcs = false;
  List<CodigoFalha>? _dtcs;
  String? _erroDtc;
  DateTime? _horaDtc;

  Future<void> _lerDtcs() async {
    final ler = widget.onLerDtcs;
    if (ler == null || _lendoDtcs) return;
    setState(() {
      _lendoDtcs = true;
      _erroDtc = null;
    });
    try {
      final codigos = await ler();
      if (!mounted) return;
      setState(() {
        _dtcs = codigos;
        _horaDtc = DateTime.now();
      });
    } catch (error) {
      debugPrint('Falha ao ler DTCs: $error');
      if (!mounted) return;
      setState(
        () => _erroDtc = error is StateError
            ? error.message
            : MensagensErro.bluetooth(error),
      );
    } finally {
      if (mounted) setState(() => _lendoDtcs = false);
    }
  }

  Widget _cartaoDtc(PaletaApp palette) {
    final hora = _horaDtc;
    return CartaoSecao(
      title: 'Diagnóstico (códigos de falha)',
      icon: Icons.car_repair_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lê os códigos de falha (DTCs) registrados pelas centrais do '
            'veículo via OBD-II.',
            style: TextStyle(color: palette.textoSuave, fontSize: 12),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _lendoDtcs ? null : _lerDtcs,
            icon: _lendoDtcs
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search, size: 18),
            label: Text(_lendoDtcs ? 'Lendo...' : 'Ler códigos de falha'),
          ),
          if (_erroDtc != null) ...[
            const SizedBox(height: 10),
            Text(
              _erroDtc!,
              style: const TextStyle(color: CoresAplicacao.red, fontSize: 12),
            ),
          ],
          if (_dtcs != null && _erroDtc == null) ...[
            const SizedBox(height: 12),
            if (_dtcs!.isEmpty)
              const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: CoresAplicacao.green,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text('Nenhum código de falha registrado.'),
                ],
              )
            else
              for (final dtc in _dtcs!)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CoresAplicacao.yellow.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CoresAplicacao.yellow.withValues(alpha: .45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            dtc.codigo,
                            style: TextStyle(
                              color: palette.texto,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              dtc.sistema,
                              style: TextStyle(
                                color: palette.textoSuave,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dtc.descricao,
                        style: TextStyle(color: palette.texto, fontSize: 13),
                      ),
                    ],
                  ),
                ),
            if (hora != null)
              Text(
                'Leitura às ${hora.hour.toString().padLeft(2, '0')}:'
                '${hora.minute.toString().padLeft(2, '0')}',
                style: TextStyle(color: palette.textoSuave, fontSize: 11),
              ),
          ],
        ],
      ),
    );
  }

  void _trocarModelo(String brand) {
    final versions = catalogoVeiculos[brand] ?? const <String>[];
    final version = versions.contains(widget.model)
        ? widget.model
        : (versions.isEmpty ? widget.model : versions.first);
    widget.onVehicleChanged(brand, version, widget.year);
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final connected = widget.connected;
    final connectionColor = connected
        ? CoresAplicacao.green
        : widget.isConnecting
        ? CoresAplicacao.yellow
        : palette.textoSuave;
    final versions = _comValorAtual(
      catalogoVeiculos[widget.brand] ?? const [],
      widget.model,
    );

    return SelectionContainer.disabled(
      child: ConteudoPagina(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CabecalhoPagina(
              title: 'Configuração',
              subtitle: 'Veículo, conexão e preferências',
              badge: SeloStatus(
                text: connected ? 'CONECTADO' : 'DESCONECTADO',
                color: connected ? CoresAplicacao.green : CoresAplicacao.red,
              ),
            ),
            const SizedBox(height: 20),
            CartaoSecao(
              title: 'Veículo',
              icon: Icons.directions_car_filled_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.brand} ${widget.model}',
                    style: TextStyle(
                      color: palette.texto,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Ano ${widget.year} • Ecossistema Stellantis',
                    style: TextStyle(color: palette.textoSuave, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  const RotuloCampo('MODELO'),
                  const SizedBox(height: 6),
                  SeletorDropdown(
                    value: widget.brand,
                    items: _comValorAtual(
                      catalogoVeiculos.keys.toList(),
                      widget.brand,
                    ),
                    onChanged: _trocarModelo,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const RotuloCampo('VERSÃO'),
                            const SizedBox(height: 6),
                            SeletorDropdown(
                              value: widget.model,
                              items: versions,
                              onChanged: (v) => widget.onVehicleChanged(
                                widget.brand,
                                v,
                                widget.year,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const RotuloCampo('ANO'),
                            const SizedBox(height: 6),
                            SeletorDropdown(
                              value: widget.year,
                              items: _comValorAtual(
                                anosDisponiveis,
                                widget.year,
                              ),
                              onChanged: (v) => widget.onVehicleChanged(
                                widget.brand,
                                widget.model,
                                v,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (widget.isRecording) ...[
                    const SizedBox(height: 10),
                    Text(
                      'A gravação atual mantém o veículo do momento em que começou.',
                      style: TextStyle(color: palette.textoSuave, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            CartaoSecao(
              title: 'Conexão ESP32',
              icon: Icons.bluetooth,
              child: Column(
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: connectionColor.withValues(alpha: .12),
                          border: Border.all(
                            color: connectionColor.withValues(alpha: .5),
                          ),
                        ),
                        child: Icon(
                          connected
                              ? Icons.bluetooth_connected
                              : widget.isConnecting
                              ? Icons.bluetooth_searching
                              : Icons.bluetooth_disabled,
                          color: connectionColor,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              connected
                                  ? 'Status: Conectado${widget.deviceName == null ? '' : ' • ${widget.deviceName}'}'
                                  : 'Status: Desconectado',
                              style: TextStyle(
                                color: palette.texto,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              connected
                                  ? widget.viaUsb
                                        ? 'ESP32 conectado pelo cabo USB'
                                        : 'ESP32 conectado por Bluetooth Low Energy'
                                  : widget.onConnectUsb != null
                                  ? 'Ligue o ESP32 e ative o Bluetooth, ou use o cabo USB'
                                  : 'Ligue o ESP32 e ative o Bluetooth',
                              style: TextStyle(
                                color: palette.textoSuave,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: connected
                        ? OutlinedButton.icon(
                            onPressed: widget.isConnecting
                                ? null
                                : widget.onConnect,
                            icon: const Icon(Icons.link_off, size: 18),
                            label: const Text('DESCONECTAR ESP32'),
                          )
                        : FilledButton.icon(
                            onPressed: widget.isConnecting
                                ? null
                                : widget.onConnect,
                            icon: widget.isConnecting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.bluetooth_searching,
                                    size: 18,
                                  ),
                            label: Text(
                              widget.isConnecting
                                  ? 'CONECTANDO AO ESP32...'
                                  : 'CONECTAR ESP32 VIA BLE',
                            ),
                          ),
                  ),
                  if (!connected && widget.onConnectUsb != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: widget.isConnecting
                            ? null
                            : widget.onConnectUsb,
                        icon: const Icon(Icons.usb, size: 18),
                        label: const Text('CONECTAR VIA CABO USB'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _copiarDiagnostico,
                      icon: const Icon(Icons.content_copy, size: 16),
                      label: const Text('Copiar diagnóstico'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            CartaoSecao(
              title: 'Gravação de log',
              icon: Icons.fiber_manual_record_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isRecording
                        ? 'Gravando telemetria e frames CAN da sessão atual.'
                        : 'Grava telemetria e frames CAN no banco local.',
                    style: TextStyle(color: palette.textoSuave, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: widget.onToggleRecording ?? () {},
                      icon: Icon(
                        widget.isRecording
                            ? Icons.stop_circle_outlined
                            : Icons.fiber_manual_record,
                        size: 18,
                      ),
                      label: Text(
                        widget.isRecording ? 'PARAR LOG' : 'GRAVAR LOG',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: widget.isRecording
                            ? CoresAplicacao.red
                            : CoresAplicacao.green,
                        side: BorderSide(
                          color: widget.isRecording
                              ? CoresAplicacao.red
                              : CoresAplicacao.green,
                        ),
                        backgroundColor:
                            (widget.isRecording
                                    ? CoresAplicacao.red
                                    : CoresAplicacao.green)
                                .withValues(alpha: .06),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.onLerDtcs != null) ...[
              const SizedBox(height: 14),
              _cartaoDtc(palette),
            ],
            if (widget.onLimitesChanged != null) ...[
              const SizedBox(height: 14),
              CartaoSecao(
                title: 'Alertas de telemetria',
                icon: Icons.notifications_active_outlined,
                trailing: Switch.adaptive(
                  value: widget.limites.ativo,
                  onChanged: (value) => widget.onLimitesChanged!(
                    widget.limites.copyWith(ativo: value),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.limites.ativo
                          ? 'Água até ${widget.limites.temperaturaAguaMax.toStringAsFixed(0)} °C • '
                                'bateria ${widget.limites.bateriaMin.toStringAsFixed(1)} a ${widget.limites.bateriaMax.toStringAsFixed(1)} V • '
                                'RPM até ${widget.limites.rpmMax.toStringAsFixed(0)} • '
                                'velocidade até ${widget.limites.velocidadeMax.toStringAsFixed(0)} km/h'
                          : 'Alertas desligados.',
                      style: TextStyle(color: palette.textoSuave, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result = await showDialog<LimitesAlerta>(
                          context: context,
                          builder: (_) =>
                              _DialogoLimites(limites: widget.limites),
                        );
                        if (result != null) widget.onLimitesChanged!(result);
                      },
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Configurar limites'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            CartaoSecao(
              child: Row(
                children: [
                  Icon(
                    widget.isDarkMode
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    color: palette.destaque,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tema',
                      style: TextStyle(
                        color: palette.texto,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Text(
                    widget.isDarkMode ? 'Escuro' : 'Claro',
                    style: TextStyle(
                      color: palette.textoSuave,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    value: widget.isDarkMode,
                    onChanged: widget.onThemeChanged,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RotuloCampo extends StatelessWidget {
  final String text;
  const RotuloCampo(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Text(
      text,
      style: TextStyle(
        color: scheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: .6,
      ),
    );
  }
}

class SeletorDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const SeletorDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: palette.superficie2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.borda),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(12),
          dropdownColor: palette.superficie2,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: palette.destaque,
            size: 22,
          ),
          style: TextStyle(
            color: palette.texto,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, style: TextStyle(color: palette.texto)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _DialogoLimites extends StatefulWidget {
  final LimitesAlerta limites;

  const _DialogoLimites({required this.limites});

  @override
  State<_DialogoLimites> createState() => _DialogoLimitesState();
}

class _DialogoLimitesState extends State<_DialogoLimites> {
  final _formKey = GlobalKey<FormState>();
  late final _agua = _controller(widget.limites.temperaturaAguaMax, 0);
  late final _batMin = _controller(widget.limites.bateriaMin, 1);
  late final _batMax = _controller(widget.limites.bateriaMax, 1);
  late final _rpm = _controller(widget.limites.rpmMax, 0);
  late final _velocidade = _controller(widget.limites.velocidadeMax, 0);

  TextEditingController _controller(double value, int decimals) =>
      TextEditingController(
        text: value.toStringAsFixed(decimals).replaceAll('.', ','),
      );

  double? _ler(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  String? _validar(String? value) {
    final number = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (number == null || !number.isFinite || number < 0) {
      return 'Informe um número válido.';
    }
    return null;
  }

  @override
  void dispose() {
    for (final c in [_agua, _batMin, _batMax, _rpm, _velocidade]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _campo(TextEditingController c, String label, String sufixo) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, suffixText: sufixo),
          validator: _validar,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.notifications_active_outlined),
      title: const Text('Limites de alerta'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _campo(_agua, 'Temperatura máxima da água', '°C'),
                Row(
                  children: [
                    Expanded(child: _campo(_batMin, 'Bateria mínima', 'V')),
                    const SizedBox(width: 10),
                    Expanded(child: _campo(_batMax, 'Bateria máxima', 'V')),
                  ],
                ),
                _campo(_rpm, 'RPM máximo', 'rpm'),
                _campo(_velocidade, 'Velocidade máxima', 'km/h'),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, const LimitesAlerta()),
          child: const Text('Restaurar padrão'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final batMin = _ler(_batMin)!;
            final batMax = _ler(_batMax)!;
            if (batMin >= batMax) {
              mostrarAviso(
                context,
                'A bateria mínima deve ser menor que a máxima.',
                tipo: TipoAviso.erro,
              );
              return;
            }
            Navigator.pop(
              context,
              widget.limites.copyWith(
                temperaturaAguaMax: _ler(_agua),
                bateriaMin: batMin,
                bateriaMax: batMax,
                rpmMax: _ler(_rpm),
                velocidadeMax: _ler(_velocidade),
              ),
            );
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
