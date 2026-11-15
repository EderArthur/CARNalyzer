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
  final bool isConnecting;
  final String? deviceName;
  final VoidCallback? onToggleRecording;
  final void Function(String brand, String model, String year) onVehicleChanged;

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
    this.isConnecting = false,
    this.deviceName,
    this.onToggleRecording,
    required this.onVehicleChanged,
  });

  @override
  State<PaginaVeiculo> createState() => _PaginaVeiculoState();
}

class _PaginaVeiculoState extends State<PaginaVeiculo> {
  @override
  Widget build(BuildContext context) {
    final isLight = !widget.isDarkMode;
    final cardColor = isLight ? CoresAplicacao.lightCard : CoresAplicacao.card;
    final borderColor = isLight
        ? CoresAplicacao.lightBorder
        : CoresAplicacao.border;
    final textColor = isLight ? CoresAplicacao.lightText : CoresAplicacao.text;
    final mutedColor = isLight
        ? CoresAplicacao.lightMuted
        : CoresAplicacao.muted;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final horizontalPadding = compact ? 14.0 : 20.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12,
            horizontalPadding,
            18,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: compact ? double.infinity : 420,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CabecalhoPagina(
                  title: 'Configuração',
                  subtitle: 'Selecione o veículo do ecossistema Stellantis',
                  badge: SeloStatus(
                    text: widget.connected ? 'CONNECTED' : 'DISCONNECTED',
                    color: widget.connected
                        ? CoresAplicacao.green
                        : CoresAplicacao.red,
                  ),
                ),
                const SizedBox(height: 20),
                const RotuloCampo('MARCA / BRAND'),
                const SizedBox(height: 7),
                SeletorDropdown(
                  value: widget.brand,
                  items: const ['Fastback', 'Pulse', 'Toro', 'Compass'],
                  onChanged: (v) =>
                      widget.onVehicleChanged(v, widget.model, widget.year),
                ),
                const SizedBox(height: 14),
                const RotuloCampo('MODELO / MODEL'),
                const SizedBox(height: 7),
                SeletorDropdown(
                  value: widget.model,
                  items: const ['Impétus', 'Limited', 'Audace', 'Longitude'],
                  onChanged: (v) =>
                      widget.onVehicleChanged(widget.brand, v, widget.year),
                ),
                const SizedBox(height: 14),
                const RotuloCampo('ANO FABRICAÇÃO'),
                const SizedBox(height: 7),
                SeletorDropdown(
                  value: widget.year,
                  items: const ['2026', '2025', '2024', '2023'],
                  onChanged: (v) =>
                      widget.onVehicleChanged(widget.brand, widget.model, v),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.light_mode_outlined,
                        color: CoresAplicacao.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tema',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        widget.isDarkMode ? 'Escuro' : 'Claro',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch.adaptive(
                        value: widget.isDarkMode,
                        activeThumbColor: CoresAplicacao.orange,
                        onChanged: widget.onThemeChanged,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: CoresAplicacao.orange.withValues(alpha: .06),
                          border: Border.all(
                            color: CoresAplicacao.orange.withValues(alpha: .25),
                          ),
                        ),
                        child: Icon(
                          Icons.bluetooth,
                          color: widget.connected
                              ? CoresAplicacao.green
                              : CoresAplicacao.orange,
                          size: 29,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.connected
                            ? 'Status: Conectado${widget.deviceName == null ? '' : ' • ${widget.deviceName}'}'
                            : 'Status: Desconectado',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.connected
                            ? 'ESP32 conectado por Bluetooth Low Energy'
                            : 'Ligue o ESP32 e ative o Bluetooth',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor, fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: compact ? 42 : 46,
                  child: OutlinedButton.icon(
                    onPressed: widget.onToggleRecording ?? () {},
                    icon: Icon(
                      widget.isRecording
                          ? Icons.stop_circle_outlined
                          : Icons.videocam_outlined,
                      size: 17,
                      color: widget.isRecording
                          ? CoresAplicacao.red
                          : CoresAplicacao.green,
                    ),
                    label: Text(
                      widget.isRecording ? 'PARAR LOG' : 'GRAVAR LOG',
                      style: TextStyle(
                        color: widget.isRecording
                            ? CoresAplicacao.red
                            : CoresAplicacao.green,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 11 : 12,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: widget.isRecording
                            ? CoresAplicacao.red
                            : CoresAplicacao.green,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      backgroundColor: widget.isRecording
                          ? CoresAplicacao.red.withValues(alpha: .04)
                          : CoresAplicacao.green.withValues(alpha: .04),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: compact ? 42 : 46,
                  child: OutlinedButton.icon(
                    onPressed: widget.isConnecting ? null : widget.onConnect,
                    icon: Icon(
                      widget.isConnecting
                          ? Icons.bluetooth_searching
                          : Icons.bluetooth,
                      size: 17,
                      color: widget.connected
                          ? CoresAplicacao.green
                          : CoresAplicacao.yellow,
                    ),
                    label: Text(
                      widget.isConnecting
                          ? 'CONECTANDO AO ESP32...'
                          : widget.connected
                          ? 'DESCONECTAR ESP32'
                          : 'CONECTAR ESP32 VIA BLE',
                      style: TextStyle(
                        color: widget.connected
                            ? CoresAplicacao.green
                            : CoresAplicacao.yellow,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 10.5 : 12,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: widget.connected
                            ? CoresAplicacao.green
                            : CoresAplicacao.yellow,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      backgroundColor: widget.connected
                          ? CoresAplicacao.green.withValues(alpha: .04)
                          : CoresAplicacao.yellow.withValues(alpha: .04),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
        fontSize: 9,
        fontWeight: FontWeight.w800,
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
    final isLight = Theme.of(context).brightness == Brightness.light;
    final surfaceColor = isLight
        ? CoresAplicacao.lightSurface
        : CoresAplicacao.surface;
    final surfaceColor2 = isLight
        ? CoresAplicacao.lightSurface2
        : CoresAplicacao.surface2;
    final borderColor = isLight
        ? CoresAplicacao.lightBorder
        : CoresAplicacao.border;
    final textColor = isLight ? CoresAplicacao.lightText : CoresAplicacao.text;

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: surfaceColor2,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: CoresAplicacao.orange,
            size: 20,
          ),
          style: TextStyle(color: textColor, fontSize: 12),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, style: TextStyle(color: textColor)),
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
