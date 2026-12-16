part of '../main.dart';

class PaginaLogs extends StatefulWidget {
  final List<EntradaLog> logs;
  final LogAnalysisController? analysis;
  final VoidCallback? onAnalyzeFile;
  final Future<List<FrameTelemetria>> Function(int logId)? onLoadFrames;
  final Future<List<FrameCan>> Function(int logId)? onLoadCanFrames;
  final Future<void> Function(EntradaLog log) onUpdateLog;
  final Future<bool> Function(EntradaLog log) onDeleteLog;

  /// Exporta o banco; retorna `false` se o usuário cancelar o salvamento.
  final Future<Object?> Function()? onExportDatabase;
  final Future<bool> Function(Uint8List bytes, String name, String mimeType)?
  onSaveFile;

  /// Mostra o banner do piloto no fim da lista, longe das abas.
  final bool mostrarAnuncio;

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
    this.onSaveFile,
    this.mostrarAnuncio = false,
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
  String _busca = '';
  _FiltroLog _filtro = _FiltroLog.todos;
  int _limiteTelemetria = _passoLinhas;
  int _limiteCan = _passoLinhas;

  static const _passoLinhas = 100;

  bool _modoSelecao = false;
  final Set<int> _selecionados = {};
  bool _gerandoPdf = false;
  String? _exportando;

  int _chave(int index) => widget.logs[index].id ?? -(index + 1);

  Future<bool> _salvar(Uint8List bytes, String name, String mime) =>
      (widget.onSaveFile ?? salvarArquivo)(bytes, name, mime);

  Future<void> _exportarLog(EntradaLog log, String formato) async {
    if (_exportando != null) return;
    final base = ExportadorLog.nomeBase(log);
    setState(() => _exportando = formato);
    try {
      final (bytes, name, mime) = switch (formato) {
        'pdf' => (
          await gerarRelatorioPdf([
            DadosRelatorioLog(
              log: log,
              telemetria: _selectedFrames,
              can: _selectedCanFrames,
            ),
          ]),
          '$base.pdf',
          'application/pdf',
        ),
        'csv_telemetria' => (
          ExportadorLog.csvTelemetria(_selectedFrames),
          '${base}_telemetria.csv',
          'text/csv',
        ),
        'csv_can' => (
          ExportadorLog.csvCan(_selectedCanFrames),
          '${base}_can.csv',
          'text/csv',
        ),
        'xlsx' => (
          gerarExcelLog(
            DadosRelatorioLog(
              log: log,
              telemetria: _selectedFrames,
              can: _selectedCanFrames,
            ),
          ),
          '$base.xlsx',
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
        'asc' => (
          ExportadorLog.asc(log, _selectedCanFrames),
          '$base.asc',
          'text/plain',
        ),
        _ => (
          ExportadorLog.json(log, _selectedFrames, _selectedCanFrames),
          '$base.json',
          'application/json',
        ),
      };
      final saved = await _salvar(bytes, name, mime);
      if (!mounted || !saved) return;
      mostrarAviso(context, 'Arquivo $name salvo.', tipo: TipoAviso.sucesso);
    } catch (error, stackTrace) {
      debugPrint('Não foi possível exportar o log: $error\n$stackTrace');
      if (!mounted) return;
      mostrarAviso(
        context,
        'Não foi possível exportar o log. ${MensagensErro.geral(error)}',
        tipo: TipoAviso.erro,
      );
    } finally {
      if (mounted) setState(() => _exportando = null);
    }
  }

  Future<List<DadosRelatorioLog>> _carregarSelecionados() async {
    // A lista mostra o mais recente primeiro; aqui a ordem é cronológica.
    final indices = [
      for (var i = widget.logs.length - 1; i >= 0; i--)
        if (_selecionados.contains(_chave(i))) i,
    ];
    final loadFrames = widget.onLoadFrames;
    final loadCan = widget.onLoadCanFrames;
    return [
      for (final index in indices)
        DadosRelatorioLog(
          log: widget.logs[index],
          telemetria: widget.logs[index].id == null || loadFrames == null
              ? const []
              : await loadFrames(widget.logs[index].id!),
          can: widget.logs[index].id == null || loadCan == null
              ? const []
              : await loadCan(widget.logs[index].id!),
        ),
    ];
  }

  Future<void> _compararSelecionados() async {
    if (_selecionados.length != 2 || _gerandoPdf) return;
    setState(() => _gerandoPdf = true);
    try {
      final itens = await _carregarSelecionados();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ComparacaoSessoesPage(a: itens[0], b: itens[1]),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Não foi possível comparar as sessões: $error\n$stackTrace');
      if (!mounted) return;
      mostrarAviso(
        context,
        'Não foi possível comparar as sessões. ${MensagensErro.geral(error)}',
        tipo: TipoAviso.erro,
      );
    } finally {
      if (mounted) setState(() => _gerandoPdf = false);
    }
  }

  Future<void> _gerarPdfSelecionados() async {
    if (_gerandoPdf) return;
    // A lista mostra o mais recente primeiro; o relatório segue a ordem
    // cronológica, do log mais antigo para o mais novo.
    final indices = [
      for (var i = widget.logs.length - 1; i >= 0; i--)
        if (_selecionados.contains(_chave(i))) i,
    ];
    if (indices.isEmpty) return;
    setState(() => _gerandoPdf = true);
    try {
      final itens = <DadosRelatorioLog>[];
      for (final index in indices) {
        final log = widget.logs[index];
        final id = log.id;
        final loadFrames = widget.onLoadFrames;
        final loadCan = widget.onLoadCanFrames;
        itens.add(
          DadosRelatorioLog(
            log: log,
            telemetria: id == null || loadFrames == null
                ? const []
                : await loadFrames(id),
            can: id == null || loadCan == null ? const [] : await loadCan(id),
          ),
        );
      }
      final bytes = await gerarRelatorioPdf(itens);
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}'
          '_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
      final name = itens.length == 1
          ? '${ExportadorLog.nomeBase(itens.single.log)}.pdf'
          : 'carnalyzer_relatorio_${itens.length}_logs_$stamp.pdf';
      final saved = await _salvar(bytes, name, 'application/pdf');
      if (!mounted || !saved) return;
      setState(() {
        _modoSelecao = false;
        _selecionados.clear();
      });
      mostrarAviso(
        context,
        'Relatório com ${itens.length} log(s) salvo em $name.',
        tipo: TipoAviso.sucesso,
      );
    } catch (error, stackTrace) {
      debugPrint('Não foi possível gerar o PDF: $error\n$stackTrace');
      if (!mounted) return;
      mostrarAviso(
        context,
        'Não foi possível gerar o PDF. ${MensagensErro.geral(error)}',
        tipo: TipoAviso.erro,
      );
    } finally {
      if (mounted) setState(() => _gerandoPdf = false);
    }
  }

  Future<void> _exportarBanco() async {
    final exportDatabase = widget.onExportDatabase;
    if (exportDatabase == null || _isExportingDatabase) return;

    setState(() => _isExportingDatabase = true);
    try {
      final result = await exportDatabase();
      if (!mounted || result == false) return;
      mostrarAviso(
        context,
        'Banco SQLite baixado com sucesso.',
        tipo: TipoAviso.sucesso,
      );
    } on Exception catch (error, stackTrace) {
      debugPrint(
        'Não foi possível exportar o banco SQLite: $error\n$stackTrace',
      );
      if (!mounted) return;
      mostrarAviso(
        context,
        'Não foi possível exportar o banco. ${MensagensErro.geral(error)}',
        tipo: TipoAviso.erro,
      );
    } finally {
      if (mounted) setState(() => _isExportingDatabase = false);
    }
  }

  @override
  void didUpdateWidget(covariant PaginaLogs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final keys = {for (var i = 0; i < widget.logs.length; i++) _chave(i)};
    _selecionados.removeWhere((key) => !keys.contains(key));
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
      _limiteTelemetria = _passoLinhas;
      _limiteCan = _passoLinhas;
      _selectedFrames = const [];
      _selectedCanFrames = const [];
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
        _frameLoadError = MensagensErro.geral(error);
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
                  spacing: 14,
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
        icon: const Icon(Icons.delete_outline, color: CoresAplicacao.red),
        title: const Text('Excluir log?'),
        content: Text(
          '"${log.vehicle}" (${log.timestamp}) e todos os frames gravados '
          'serão excluídos permanentemente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: CoresAplicacao.red,
              foregroundColor: Colors.white,
            ),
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

  static String _duracao(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final rest = seconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}';
  }

  static String _horario(DateTime value) =>
      value.toLocal().toString().split('.').first;

  bool _correspondeFiltro(EntradaLog log) {
    final matchesFilter = switch (_filtro) {
      _FiltroLog.todos => true,
      _FiltroLog.concluidos => log.status == EntradaLog.completedStatus,
      _FiltroLog.interrompidos => log.status == EntradaLog.interruptedStatus,
      _FiltroLog.simulacao => log.sourceDevice == 'simulation',
    };
    if (!matchesFilter) return false;
    final query = _busca.trim().toLowerCase();
    if (query.isEmpty) return true;
    return log.vehicle.toLowerCase().contains(query) ||
        log.summary.toLowerCase().contains(query) ||
        log.timestamp.toLowerCase().contains(query) ||
        (log.sourceDevice ?? '').toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final visible = [
      for (var i = 0; i < widget.logs.length; i++)
        if (_correspondeFiltro(widget.logs[i])) i,
    ];
    final totalSeconds = widget.logs.fold<int>(
      0,
      (sum, log) => sum + log.durationSeconds,
    );

    return ConteudoPagina(
      maxWidth: 880,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CabecalhoPagina(
            title: 'Logs',
            subtitle: 'Suas gravações e arquivos de outras ferramentas',
            badge: SeloStatus(
              text: '${widget.logs.length} SESSÕES',
              color: palette.destaque,
            ),
          ),
          if (widget.analysis != null) ...[
            const SizedBox(height: 14),
            LogImportPanel(
              controller: widget.analysis!,
              onOpened: widget.onAnalyzeFile,
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InfoChip(
                icon: Icons.folder_open_outlined,
                label: 'Sessões',
                value: '${widget.logs.length}',
              ),
              InfoChip(
                icon: Icons.timer_outlined,
                label: 'Tempo gravado',
                value: _duracao(totalSeconds),
              ),
              if (widget.onExportDatabase != null)
                OutlinedButton.icon(
                  onPressed: _isExportingDatabase ? null : _exportarBanco,
                  icon: _isExportingDatabase
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined, size: 18),
                  label: Text(
                    _isExportingDatabase
                        ? 'Preparando banco...'
                        : 'Baixar banco SQLite (.db)',
                  ),
                ),
            ],
          ),
          if (widget.logs.isNotEmpty) ...[
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => setState(() => _busca = value),
              decoration: InputDecoration(
                hintText: 'Buscar por veículo, resumo, data ou dispositivo',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busca.isEmpty
                    ? null
                    : const Icon(Icons.filter_alt, size: 18),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final filtro in _FiltroLog.values)
                  ChoiceChip(
                    label: Text(filtro.rotulo),
                    selected: _filtro == filtro,
                    onSelected: (_) => setState(() => _filtro = filtro),
                  ),
                if (!_modoSelecao)
                  ActionChip(
                    avatar: const Icon(Icons.checklist, size: 18),
                    label: const Text('Selecionar'),
                    onPressed: () => setState(() {
                      _modoSelecao = true;
                      selectedIndex = null;
                    }),
                  ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _modoSelecao
                  ? _barraSelecao(palette, visible)
                  : const SizedBox(width: double.infinity),
            ),
          ],
          const SizedBox(height: 14),
          if (widget.logs.isEmpty)
            const _EstadoVazio(
              icon: Icons.inbox_outlined,
              title: 'Nenhum log gravado ainda.',
              message:
                  'Inicie uma gravação na aba Telemetria ou abra um arquivo ASC/BLF acima.',
            )
          else if (visible.isEmpty)
            const _EstadoVazio(
              icon: Icons.search_off,
              title: 'Nenhum log corresponde à busca.',
              message: 'Ajuste o texto ou o filtro selecionado.',
            )
          else
            for (final index in visible) ...[
              _itemLog(context, palette, index),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 18),
          BannerPiloto(visivel: widget.mostrarAnuncio),
        ],
      ),
    );
  }

  Future<void> _excluirSelecionados() async {
    final selecionados = [
      for (var i = 0; i < widget.logs.length; i++)
        if (_selecionados.contains(_chave(i))) widget.logs[i],
    ];
    if (selecionados.isEmpty || _gerandoPdf) return;
    final n = selecionados.length;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: CoresAplicacao.red),
        title: Text(n == 1 ? 'Apagar 1 sessão?' : 'Apagar $n sessões?'),
        content: Text(
          n == 1
              ? 'A sessão selecionada e todos os frames gravados serão '
                    'excluídos permanentemente. Não dá para desfazer.'
              : 'As $n sessões selecionadas e todos os frames gravados serão '
                    'excluídos permanentemente. Não dá para desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: CoresAplicacao.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    for (final log in selecionados) {
      await widget.onDeleteLog(log);
      if (!mounted) return;
    }
    if (!mounted) return;
    setState(() {
      _modoSelecao = false;
      _selecionados.clear();
      selectedIndex = null;
      _selectedFrames = const [];
      _selectedCanFrames = const [];
    });
  }

  Widget _barraSelecao(PaletaApp palette, List<int> visible) {
    final visibleKeys = [for (final i in visible) _chave(i)];
    final selectedVisible = visibleKeys.where(_selecionados.contains).length;
    final allValue = selectedVisible == 0
        ? false
        : selectedVisible == visibleKeys.length
        ? true
        : null;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      decoration: BoxDecoration(
        color: palette.destaque.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.destaque.withValues(alpha: .4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              Checkbox(
                tristate: true,
                value: allValue,
                onChanged: (_) => setState(() {
                  if (allValue == true) {
                    _selecionados.removeAll(visibleKeys);
                  } else {
                    _selecionados.addAll(visibleKeys);
                  }
                }),
              ),
              Expanded(
                child: Text(
                  _selecionados.isEmpty
                      ? 'Toque nos logs para selecionar'
                      : '${_selecionados.length} selecionado(s)',
                  style: TextStyle(
                    color: palette.texto,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 6,
            children: [
              TextButton(
                onPressed: _gerandoPdf
                    ? null
                    : () => setState(() {
                        _modoSelecao = false;
                        _selecionados.clear();
                      }),
                child: const Text('Cancelar'),
              ),
              Tooltip(
                message: 'Selecione exatamente 2 logs para comparar',
                child: OutlinedButton.icon(
                  onPressed: _selecionados.length == 2 && !_gerandoPdf
                      ? _compararSelecionados
                      : null,
                  icon: const Icon(Icons.compare_arrows, size: 18),
                  label: const Text('Comparar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _selecionados.isEmpty || _gerandoPdf
                    ? null
                    : _excluirSelecionados,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: CoresAplicacao.red,
                ),
                label: const Text(
                  'Apagar',
                  style: TextStyle(color: CoresAplicacao.red),
                ),
              ),
              FilledButton.icon(
                onPressed: _selecionados.isEmpty || _gerandoPdf
                    ? null
                    : _gerarPdfSelecionados,
                icon: _gerandoPdf
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(_gerandoPdf ? 'Gerando...' : 'Gerar PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: CoresAplicacao.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _itemLog(BuildContext context, PaletaApp palette, int index) {
    final log = widget.logs[index];
    final selected = selectedIndex == index;
    final status = _StatusVisual.de(log);
    final simulated = log.sourceDevice == 'simulation';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: palette.superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? palette.destaque : palette.borda,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _modoSelecao
                ? () => setState(() {
                    final key = _chave(index);
                    if (!_selecionados.remove(key)) _selecionados.add(key);
                  })
                : () => _abrirLog(index),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  if (_modoSelecao)
                    Checkbox(
                      value: _selecionados.contains(_chave(index)),
                      onChanged: (value) => setState(() {
                        final key = _chave(index);
                        if (value == true) {
                          _selecionados.add(key);
                        } else {
                          _selecionados.remove(key);
                        }
                      }),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: status.color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        simulated ? Icons.science_outlined : status.icon,
                        color: status.color,
                        size: 20,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log.vehicle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.texto,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${log.timestamp} • ${_duracao(log.durationSeconds)}',
                          style: TextStyle(
                            color: palette.textoSuave,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SeloStatus(
                            text: status.label,
                            color: status.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_modoSelecao)
                    const SizedBox(width: 8)
                  else if (MediaQuery.sizeOf(context).width < 420)
                    IconButton(
                      tooltip: 'Visualizar',
                      onPressed: () => _abrirLog(index),
                      color: palette.destaque,
                      icon: Icon(
                        selected ? Icons.expand_less : Icons.expand_more,
                      ),
                    )
                  else
                    TextButton.icon(
                      onPressed: () => _abrirLog(index),
                      icon: Icon(
                        selected ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                      ),
                      label: const Text('Visualizar'),
                      style: TextButton.styleFrom(
                        foregroundColor: palette.destaque,
                      ),
                    ),
                  if (!_modoSelecao)
                    PopupMenuButton<String>(
                      tooltip: 'Mais ações',
                      onSelected: (value) {
                        if (value == 'edit') _editarLog(index);
                        if (value == 'delete') _confirmarExclusao(index);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            dense: true,
                            leading: Icon(Icons.edit_outlined),
                            title: Text('Editar log'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.delete_outline,
                              color: CoresAplicacao.red,
                            ),
                            title: Text(
                              'Excluir log',
                              style: TextStyle(color: CoresAplicacao.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: selected && !_modoSelecao
                ? _detalhes(context, palette, log)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _detalhes(BuildContext context, PaletaApp palette, EntradaLog log) {
    final titleStyle = TextStyle(
      color: palette.texto,
      fontSize: 13,
      fontWeight: FontWeight.w800,
    );
    final mutedStyle = TextStyle(color: palette.textoSuave, fontSize: 12);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: palette.borda)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text('Registro de Log', style: titleStyle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip(
                icon: Icons.directions_car_outlined,
                label: 'Veículo',
                value: log.vehicle,
                accent: palette.destaque,
              ),
              InfoChip(
                icon: Icons.timer_outlined,
                label: 'Duração',
                value: _duracao(log.durationSeconds),
              ),
              InfoChip(
                icon: Icons.event_outlined,
                label: 'Data',
                value: log.timestamp,
              ),
              InfoChip(
                icon: Icons.flag_outlined,
                label: 'Estado',
                value: _StatusVisual.de(log).label,
                accent: _StatusVisual.de(log).color,
              ),
              if (log.sourceDevice != null)
                InfoChip(
                  icon: Icons.bluetooth,
                  label: 'Dispositivo BLE',
                  value: log.sourceDevice!,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(log.summary, style: mutedStyle),
          const SizedBox(height: 12),
          Text('Exportar', style: titleStyle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (formato, icon, label) in const [
                ('pdf', Icons.picture_as_pdf_outlined, 'PDF'),
                ('xlsx', Icons.table_view_outlined, 'Excel'),
                (
                  'csv_telemetria',
                  Icons.table_chart_outlined,
                  'CSV telemetria',
                ),
                ('csv_can', Icons.grid_on_outlined, 'CSV CAN'),
                ('asc', Icons.description_outlined, 'ASC (Vector)'),
                ('json', Icons.data_object, 'JSON'),
              ])
                OutlinedButton.icon(
                  onPressed: _isLoadingFrames || _exportando != null
                      ? null
                      : () => _exportarLog(log, formato),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: _exportando == formato
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon, size: 16),
                  label: Text(label),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Frames de telemetria (${_selectedFrames.length})',
            style: titleStyle,
          ),
          const SizedBox(height: 8),
          if (_isLoadingFrames)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_frameLoadError != null)
            Text(
              'Não foi possível carregar os frames. $_frameLoadError',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            )
          else if (_selectedFrames.isEmpty)
            Text(
              'Nenhum frame de telemetria foi salvo nesta gravação.',
              style: mutedStyle,
            )
          else
            _TabelaFrames(
              palette: palette,
              columns: const [
                'Horário',
                'Velocidade km/h',
                'RPM',
                'Odômetro km',
                'Temp. °C',
                'Bateria V',
              ],
              total: _selectedFrames.length,
              limit: _limiteTelemetria,
              onShowMore: () =>
                  setState(() => _limiteTelemetria += _passoLinhas * 4),
              rows: [
                for (final frame in _selectedFrames.take(_limiteTelemetria))
                  [
                    _horario(frame.capturedAt),
                    frame.speedKmh.toStringAsFixed(1),
                    frame.rpm.toStringAsFixed(0),
                    frame.odometerKm.toStringAsFixed(2),
                    frame.coolantTempC.toStringAsFixed(1),
                    frame.batteryVoltage.toStringAsFixed(1),
                  ],
              ],
            ),
          const SizedBox(height: 16),
          Text('Frames CAN (${_selectedCanFrames.length})', style: titleStyle),
          const SizedBox(height: 8),
          if (_isLoadingFrames)
            const SizedBox.shrink()
          else if (_selectedCanFrames.isEmpty)
            Text('Nenhum frame CAN recebido nesta gravação.', style: mutedStyle)
          else
            _TabelaFrames(
              palette: palette,
              monospace: true,
              columns: const [
                'Horário',
                'ID',
                'Tipo',
                'RTR',
                'DLC',
                'Dados (hex)',
              ],
              total: _selectedCanFrames.length,
              limit: _limiteCan,
              onShowMore: () => setState(() => _limiteCan += _passoLinhas * 4),
              rows: [
                for (final frame in _selectedCanFrames.take(_limiteCan))
                  [
                    _horario(frame.capturedAt),
                    frame.formattedCanId,
                    frame.extended ? 'Estendido' : 'Padrão',
                    frame.remoteRequest ? 'Sim' : 'Não',
                    frame.dlc.toString(),
                    frame.dataHex.isEmpty ? '—' : frame.dataHex,
                  ],
              ],
            ),
          const SizedBox(height: 14),
          Material(
            color: palette.superficie2,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: const Icon(Icons.data_object, size: 18),
              title: Text('Ver dados persistidos (JSON)', style: titleStyle),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert({
                      'logs': [
                        {'id': log.id, ...log.toMap()},
                      ],
                      'log_frames': _selectedFrames
                          .map((frame) => {'id': frame.id, ...frame.toMap()})
                          .toList(),
                      'can_frames': _selectedCanFrames
                          .map((frame) => {'id': frame.id, ...frame.toMap()})
                          .toList(),
                    }),
                    style: TextStyle(
                      color: palette.texto,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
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

enum _FiltroLog {
  todos('Todos'),
  concluidos('Concluídos'),
  interrompidos('Interrompidos'),
  simulacao('Simulação');

  final String rotulo;
  const _FiltroLog(this.rotulo);
}

class _StatusVisual {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusVisual(this.label, this.color, this.icon);

  static _StatusVisual de(EntradaLog log) => switch (log.status) {
    EntradaLog.recordingStatus => const _StatusVisual(
      'GRAVANDO',
      CoresAplicacao.red,
      Icons.fiber_manual_record,
    ),
    EntradaLog.interruptedStatus => const _StatusVisual(
      'INTERROMPIDO',
      CoresAplicacao.yellow,
      Icons.warning_amber_rounded,
    ),
    _ => const _StatusVisual(
      'CONCLUÍDO',
      CoresAplicacao.green,
      Icons.check_circle_outline,
    ),
  };
}

class _EstadoVazio extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EstadoVazio({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: palette.superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.borda),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: palette.textoSuave),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.texto,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.textoSuave, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _TabelaFrames extends StatelessWidget {
  final PaletaApp palette;
  final List<String> columns;
  final List<List<String>> rows;
  final int total;
  final int limit;
  final VoidCallback onShowMore;
  final bool monospace;

  const _TabelaFrames({
    required this.palette,
    required this.columns,
    required this.rows,
    required this.total,
    required this.limit,
    required this.onShowMore,
    this.monospace = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.borda),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 12,
              headingRowHeight: 38,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 36,
              headingRowColor: WidgetStatePropertyAll(
                palette.destaque.withValues(alpha: .12),
              ),
              columns: [
                for (final label in columns)
                  DataColumn(
                    label: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: palette.texto,
                      ),
                    ),
                  ),
              ],
              rows: [
                for (final row in rows)
                  DataRow(
                    cells: [
                      for (final value in row)
                        DataCell(
                          Text(
                            value,
                            style: TextStyle(
                              color: palette.texto,
                              fontSize: 12,
                              fontFamily: monospace ? 'monospace' : null,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (total > limit) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Mostrando $limit de $total',
                style: TextStyle(color: palette.textoSuave, fontSize: 12),
              ),
              const Spacer(),
              TextButton(
                onPressed: onShowMore,
                child: const Text('Mostrar mais'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
