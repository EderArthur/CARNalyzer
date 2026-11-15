part of '../main.dart';

class PaginaRegistro extends StatelessWidget {
  const PaginaRegistro({super.key});

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return Center(
      child: Text('Registro', style: TextStyle(color: textColor, fontSize: 22)),
    );
  }
}

class PaginaLogs extends StatefulWidget {
  final List<EntradaLog> logs;
  final LogAnalysisController? analysis;
  final VoidCallback? onAnalyzeFile;
  final Future<List<FrameTelemetria>> Function(int logId)? onLoadFrames;
  final Future<List<FrameCan>> Function(int logId)? onLoadCanFrames;
  final Future<void> Function(EntradaLog log) onUpdateLog;
  final Future<bool> Function(EntradaLog log) onDeleteLog;
  final Future<void> Function()? onExportDatabase;

  const PaginaLogs({
    super.key,
    required this.logs,
    this.analysis,
    this.onAnalyzeFile,
    this.onLoadFrames,
    this.onLoadCanFrames,
    required this.onUpdateLog,
    required this.onDeleteLog,
    this.onExportDatabase,
  });

  @override
  State<PaginaLogs> createState() => _PaginaLogsState();
}

class _PaginaLogsState extends State<PaginaLogs> {
  int? selectedIndex;
  List<FrameTelemetria> _selectedFrames = const [];
  List<FrameCan> _selectedCanFrames = const [];
  bool _isLoadingFrames = false;
  bool _isExportingDatabase = false;
  String? _frameLoadError;

  Future<void> _exportarBanco() async {
    final exportDatabase = widget.onExportDatabase;
    if (exportDatabase == null || _isExportingDatabase) return;

    setState(() => _isExportingDatabase = true);
    try {
      await exportDatabase();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Banco SQLite baixado com sucesso.')),
      );
    } on Exception catch (error, stackTrace) {
      debugPrint(
        'Não foi possível exportar o banco SQLite: $error\n$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível exportar o banco: $error')),
      );
    } finally {
      if (mounted) setState(() => _isExportingDatabase = false);
    }
  }

  @override
  void didUpdateWidget(covariant PaginaLogs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = selectedIndex;
    if (index == null || index >= oldWidget.logs.length) return;

    final selectedLog = oldWidget.logs[index];
    final selectedId = selectedLog.id;
    final newIndex = selectedId == null
        ? widget.logs.indexOf(selectedLog)
        : widget.logs.indexWhere((log) => log.id == selectedId);
    if (newIndex >= 0) {
      selectedIndex = newIndex;
    } else {
      selectedIndex = null;
      _selectedFrames = const [];
      _selectedCanFrames = const [];
      _isLoadingFrames = false;
      _frameLoadError = null;
    }
  }

  List<Map<String, String>> get rows {
    if (widget.logs.isEmpty) {
      return const [];
    }

    return widget.logs.asMap().entries.map((entry) {
      final log = entry.value;
      final seconds = log.durationSeconds;
      final hours = seconds ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      final remainingSeconds = seconds % 60;
      final time =
          '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';

      return {
        'time': time,
        'id': log.id?.toString() ?? entry.key.toString(),
        'name': log.vehicle,
        'data': log.timestamp,
      };
    }).toList();
  }

  Future<void> _abrirLog(int index) async {
    if (selectedIndex == index) {
      setState(() {
        selectedIndex = null;
        _selectedFrames = const [];
        _selectedCanFrames = const [];
        _isLoadingFrames = false;
        _frameLoadError = null;
      });
      return;
    }

    final log = widget.logs[index];
    setState(() {
      selectedIndex = index;
      _selectedFrames = const [];
      _isLoadingFrames =
          log.id != null &&
          (widget.onLoadFrames != null || widget.onLoadCanFrames != null);
      _frameLoadError = null;
    });

    final logId = log.id;
    final loadFrames = widget.onLoadFrames;
    final loadCanFrames = widget.onLoadCanFrames;
    if (logId == null) return;

    try {
      final frames = loadFrames == null
          ? const <FrameTelemetria>[]
          : await loadFrames(logId);
      final canFrames = loadCanFrames == null
          ? const <FrameCan>[]
          : await loadCanFrames(logId);
      if (!mounted || selectedIndex != index) return;
      setState(() {
        _selectedFrames = frames;
        _selectedCanFrames = canFrames;
        _isLoadingFrames = false;
      });
    } on Exception catch (error, stackTrace) {
      debugPrint(
        'Não foi possível carregar os frames do log: $error\n$stackTrace',
      );
      if (!mounted || selectedIndex != index) return;
      setState(() {
        _isLoadingFrames = false;
        _frameLoadError = error.toString();
      });
    }
  }

  Future<void> _editarLog(int index) async {
    final log = widget.logs[index];
    final formKey = GlobalKey<FormState>();
    final vehicleController = TextEditingController(text: log.vehicle);
    final durationController = TextEditingController(
      text: log.durationSeconds.toString(),
    );
    final timestampController = TextEditingController(text: log.timestamp);
    final summaryController = TextEditingController(text: log.summary);

    try {
      final updatedLog = await showDialog<EntradaLog>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Editar log'),
          content: SizedBox(
            width: 360,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: vehicleController,
                      decoration: const InputDecoration(labelText: 'Veículo'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Informe o veículo.'
                          : null,
                    ),
                    TextFormField(
                      controller: durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duração (segundos)',
                      ),
                      validator: (value) {
                        final seconds = int.tryParse(value ?? '');
                        return seconds == null || seconds < 0
                            ? 'Informe uma duração válida.'
                            : null;
                      },
                    ),
                    TextFormField(
                      controller: timestampController,
                      decoration: const InputDecoration(
                        labelText: 'Data e hora',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Informe a data e hora.'
                          : null,
                    ),
                    TextFormField(
                      controller: summaryController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Resumo'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Informe o resumo.'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(
                  dialogContext,
                  log.copyWith(
                    vehicle: vehicleController.text.trim(),
                    durationSeconds: int.parse(durationController.text),
                    timestamp: timestampController.text.trim(),
                    summary: summaryController.text.trim(),
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      );

      if (updatedLog != null) await widget.onUpdateLog(updatedLog);
    } finally {
      vehicleController.dispose();
      durationController.dispose();
      timestampController.dispose();
      summaryController.dispose();
    }
  }

  Future<void> _confirmarExclusao(int index) async {
    final log = widget.logs[index];
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir log?'),
        content: const Text('Este log gravado será excluído permanentemente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: CoresAplicacao.red),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmou != true || !mounted) return;

    final excluido = await widget.onDeleteLog(log);
    if (!excluido) return;
    if (!mounted) return;
    if (selectedIndex == index) {
      setState(() {
        selectedIndex = null;
        _selectedFrames = const [];
        _selectedCanFrames = const [];
        _isLoadingFrames = false;
        _frameLoadError = null;
      });
    } else if (selectedIndex != null && selectedIndex! > index) {
      setState(() => selectedIndex = selectedIndex! - 1);
    }
  }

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
    final mutedColor = isLight
        ? CoresAplicacao.lightMuted
        : CoresAplicacao.muted;
    final buttonColor = isLight
        ? CoresAplicacao.primaryBlue
        : CoresAplicacao.orange;
    final logRows = rows;
    final selectedRow =
        selectedIndex == null || selectedIndex! >= logRows.length
        ? null
        : logRows[selectedIndex!];
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CabecalhoPagina(
              title: 'Logs',
              subtitle: 'Suas gravações e arquivos de outras ferramentas',
              badge: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: buttonColor.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: buttonColor.withValues(alpha: .35)),
                ),
                child: Text(
                  '${logRows.length}',
                  style: TextStyle(
                    color: buttonColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 9,
                  ),
                ),
              ),
            ),
            if (widget.analysis != null) ...[
              const SizedBox(height: 12),
              LogImportPanel(
                controller: widget.analysis!,
                onOpened: widget.onAnalyzeFile,
              ),
            ],
            if (widget.onExportDatabase != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _isExportingDatabase ? null : _exportarBanco,
                  icon: _isExportingDatabase
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined),
                  label: Text(
                    _isExportingDatabase
                        ? 'Preparando banco...'
                        : 'Baixar banco SQLite (.db)',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (logRows.isEmpty)
              Center(
                child: Text(
                  'Nenhum log gravado ainda.',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              )
            else ...[
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: logRows.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: borderColor),
                  itemBuilder: (context, index) {
                    final item = logRows[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item['name'] ?? '',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => _abrirLog(index),
                            style: TextButton.styleFrom(
                              foregroundColor: buttonColor,
                            ),
                            child: const Text(
                              'Visualizar',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _editarLog(index),
                            tooltip: 'Editar log',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            onPressed: () => _confirmarExclusao(index),
                            tooltip: 'Excluir log',
                            color: CoresAplicacao.red,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (selectedRow != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surfaceColor2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Registro de Log',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _DetailChip(
                                label: 'Veículo',
                                value: selectedRow['name'] ?? '',
                                color: buttonColor,
                                textColor: textColor,
                              ),
                              _DetailChip(
                                label: 'Duração',
                                value: selectedRow['time'] ?? '',
                                color: isLight
                                    ? CoresAplicacao.lightSurface
                                    : CoresAplicacao.surface,
                                textColor: textColor,
                              ),
                              _DetailChip(
                                label: 'Data',
                                value: selectedRow['data'] ?? '',
                                color: isLight
                                    ? CoresAplicacao.lightSurface
                                    : CoresAplicacao.surface,
                                textColor: textColor,
                              ),
                              _DetailChip(
                                label: 'Resumo',
                                value: widget.logs[selectedIndex!].summary,
                                color: isLight
                                    ? CoresAplicacao.lightSurface
                                    : CoresAplicacao.surface,
                                textColor: textColor,
                              ),
                              _DetailChip(
                                label: 'Estado',
                                value: widget.logs[selectedIndex!].status,
                                color: isLight
                                    ? CoresAplicacao.lightSurface
                                    : CoresAplicacao.surface,
                                textColor: textColor,
                              ),
                              if (widget.logs[selectedIndex!].sourceDevice !=
                                  null)
                                _DetailChip(
                                  label: 'Dispositivo BLE',
                                  value:
                                      widget.logs[selectedIndex!].sourceDevice!,
                                  color: isLight
                                      ? CoresAplicacao.lightSurface
                                      : CoresAplicacao.surface,
                                  textColor: textColor,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Frames de telemetria (${_selectedFrames.length})',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_isLoadingFrames)
                            const Center(child: CircularProgressIndicator())
                          else if (_frameLoadError != null)
                            Text(
                              'Não foi possível carregar os frames: $_frameLoadError',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 10,
                              ),
                            )
                          else if (_selectedFrames.isEmpty)
                            Text(
                              'Nenhum frame de telemetria foi salvo nesta gravação.',
                              style: TextStyle(color: mutedColor, fontSize: 10),
                            )
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columnSpacing: 14,
                                horizontalMargin: 0,
                                headingRowColor: WidgetStatePropertyAll(
                                  buttonColor.withValues(alpha: .12),
                                ),
                                columns:
                                    [
                                          'Horário',
                                          'Velocidade km/h',
                                          'RPM',
                                          'Odômetro km',
                                          'Temp. °C',
                                          'Bateria V',
                                        ]
                                        .map(
                                          (label) => DataColumn(
                                            label: Text(
                                              label,
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: textColor,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                rows: _selectedFrames
                                    .map(
                                      (frame) => DataRow(
                                        cells:
                                            [
                                                  frame.capturedAt
                                                      .toLocal()
                                                      .toString()
                                                      .split('.')
                                                      .first,
                                                  frame.speedKmh
                                                      .toStringAsFixed(1),
                                                  frame.rpm.toStringAsFixed(0),
                                                  frame.odometerKm
                                                      .toStringAsFixed(2),
                                                  frame.coolantTempC
                                                      .toStringAsFixed(1),
                                                  frame.batteryVoltage
                                                      .toStringAsFixed(1),
                                                ]
                                                .map(
                                                  (value) => DataCell(
                                                    Text(
                                                      value,
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontSize: 9,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          const SizedBox(height: 14),
                          Text(
                            'Frames CAN (${_selectedCanFrames.length})',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_selectedCanFrames.isEmpty)
                            Text(
                              'Nenhum frame CAN recebido nesta gravação.',
                              style: TextStyle(color: mutedColor, fontSize: 10),
                            )
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columnSpacing: 14,
                                horizontalMargin: 0,
                                headingRowColor: WidgetStatePropertyAll(
                                  buttonColor.withValues(alpha: .12),
                                ),
                                columns:
                                    [
                                          'Horário',
                                          'ID',
                                          'Tipo',
                                          'RTR',
                                          'DLC',
                                          'Dados (hex)',
                                        ]
                                        .map(
                                          (label) => DataColumn(
                                            label: Text(
                                              label,
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: textColor,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                rows: _selectedCanFrames
                                    .map(
                                      (frame) => DataRow(
                                        cells:
                                            [
                                                  frame.capturedAt
                                                      .toLocal()
                                                      .toString()
                                                      .split('.')
                                                      .first,
                                                  frame.formattedCanId,
                                                  frame.extended
                                                      ? 'Estendido'
                                                      : 'Padrão',
                                                  frame.remoteRequest
                                                      ? 'Sim'
                                                      : 'Não',
                                                  frame.dlc.toString(),
                                                  frame.dataHex.isEmpty
                                                      ? '—'
                                                      : frame.dataHex,
                                                ]
                                                .map(
                                                  (value) => DataCell(
                                                    Text(
                                                      value,
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontSize: 9,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          const SizedBox(height: 14),
                          Material(
                            color: surfaceColor2,
                            borderRadius: BorderRadius.circular(8),
                            clipBehavior: Clip.antiAlias,
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              title: Text(
                                'Ver dados persistidos (JSON)',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: SelectableText(
                                    const JsonEncoder.withIndent('  ').convert({
                                      'logs': [
                                        {
                                          'id': widget.logs[selectedIndex!].id,
                                          ...widget.logs[selectedIndex!]
                                              .toMap(),
                                        },
                                      ],
                                      'log_frames': _selectedFrames
                                          .map(
                                            (frame) => {
                                              'id': frame.id,
                                              ...frame.toMap(),
                                            },
                                          )
                                          .toList(),
                                      'can_frames': _selectedCanFrames
                                          .map(
                                            (frame) => {
                                              'id': frame.id,
                                              ...frame.toMap(),
                                            },
                                          )
                                          .toList(),
                                    }),
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color textColor;

  const _DetailChip({
    required this.label,
    required this.value,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: textColor.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: textColor.withValues(alpha: .75),
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
