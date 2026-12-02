part of '../main.dart';

const _signalColors = [
  Color(0xFF58A6FF),
  Color(0xFFFFA657),
  Color(0xFF4ADE80),
  Color(0xFFFDE047),
  Color(0xFFC084FC),
  Color(0xFFFB7185),
  Color(0xFF22D3EE),
  Color(0xFFF5F5F5),
];

class SignalGraphView extends StatefulWidget {
  final DashboardController controller;
  final LogAnalysisController? analysis;
  const SignalGraphView({super.key, required this.controller, this.analysis});
  @override
  State<SignalGraphView> createState() => _SignalGraphViewState();
}

class _SignalGraphViewState extends State<SignalGraphView> {
  final Set<String> _hidden = {};
  final Map<String, ({double min, double max})> _manual = {};
  Map<String, List<SignalPoint>>? _pausedLive;
  bool _follow = true;
  bool _pan = false;
  bool _autoY = true;
  String? _active;
  double? _start, _end, _cursor;
  double _fullStart = 0, _fullEnd = 1;
  double _gestureStart = 0, _gestureEnd = 1, _gestureX = 0;
  double _plotWidth = 300;
  // Ao vivo: largura da janela (s) e distância do cursor até o fim. O zoom
  // muda só a largura e o gráfico continua acompanhando os dados.
  double _liveSpan = 60;
  double? _liveCursorOffset;
  DateTime _lastTap = DateTime(0);
  Object? _source;
  String _request = '';
  String _cursorRequest = '';
  Timer? _debounce;
  Timer? _cursorDebounce;
  Timer? _playback;
  double _playbackSpeed = 1;

  @override
  void dispose() {
    _debounce?.cancel();
    _cursorDebounce?.cancel();
    _playback?.cancel();
    super.dispose();
  }

  Color _color(String key) {
    final saved = widget.controller.plotColors[key];
    final index = widget.controller.plotSignals.indexOf(key);
    return saved == null
        ? _signalColors[index.clamp(0, _signalColors.length - 1)]
        : Color(saved);
  }

  Map<String, List<SignalPoint>> _live() => {
    for (final key in widget.controller.plotSignals)
      key: widget.controller
          .history(key)
          .map(
            (point) => SignalPoint(
              point.at.difference(widget.controller.liveOrigin).inMicroseconds /
                  1000000,
              point.value,
            ),
          )
          .toList(),
  };
  bool get _isLive => widget.analysis?.useFile != true && _pausedLive == null;

  /// Ajusta a janela visível. Ao vivo, o zoom só muda a largura da janela;
  /// deslocar para o passado ([pausar]) congela a tela para análise.
  void _window(double start, double end, {bool pausar = false}) {
    if (_isLive && !pausar) {
      setState(() => _liveSpan = (end - start).clamp(1.0, 3600.0));
      return;
    }
    final full = _fullEnd - _fullStart;
    final span = (end - start).clamp(full < 0.001 ? full : 0.001, full);
    final left = start.clamp(
      _fullStart,
      (_fullEnd - span).clamp(_fullStart, _fullEnd),
    );
    setState(() {
      _start = left;
      _end = left + span;
      _follow = false;
      if (widget.analysis?.useFile != true) _pausedLive ??= _live();
    });
  }

  void _zoom(double factor) {
    final start = _start ?? _fullStart, end = _end ?? _fullEnd;
    final center = (_cursor ?? (start + end) / 2).clamp(start, end);
    final span = (end - start) * factor;
    _window(center - span / 2, center + span / 2);
  }

  Future<void> _addSignal() async {
    final key = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DashboardSignalPicker(
        controller: widget.controller,
        messageKeys: widget.analysis?.useFile == true
            ? widget.analysis!.log?.messageKeysByChannel[widget
                      .analysis!
                      .channel] ??
                  <String>{}
            : null,
      ),
    );
    if (key != null && mounted) {
      try {
        widget.controller.addPlotSignal(key);
      } on FormatException catch (error) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _axis(String key) async {
    final signal = widget.controller.catalog!.signals[key]!;
    final form = GlobalKey<FormState>();
    final min = TextEditingController(
      text: '${_manual[key]?.min ?? signal.minimum ?? 0}',
    );
    final max = TextEditingController(
      text: '${_manual[key]?.max ?? signal.maximum ?? 100}',
    );
    final range = await showDialog<({double min, double max})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escala do sinal'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              Text(signal.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              TextFormField(
                controller: min,
                decoration: const InputDecoration(labelText: 'Mínimo'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                validator: (s) =>
                    double.tryParse((s ?? '').replaceAll(',', '.'))?.isFinite !=
                        true
                    ? 'Número inválido'
                    : null,
              ),
              TextFormField(
                controller: max,
                decoration: const InputDecoration(labelText: 'Máximo'),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                validator: (s) {
                  final a = double.tryParse(min.text.replaceAll(',', '.')),
                      b = double.tryParse((s ?? '').replaceAll(',', '.'));
                  return a == null ||
                          b == null ||
                          !b.isFinite ||
                          b <= a ||
                          !(b - a).isFinite
                      ? 'Use um máximo maior que o mínimo'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, (
                  min: double.parse(min.text.replaceAll(',', '.')),
                  max: double.parse(max.text.replaceAll(',', '.')),
                ));
              }
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    // Text fields finish their route animation before their controllers are released.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    min.dispose();
    max.dispose();
    if (range != null && mounted) setState(() => _manual[key] = range);
  }

  ({double min, double max}) _range(
    String key,
    List<SignalPoint> points,
    double start,
    double end,
  ) {
    if (_manual.containsKey(key)) return _manual[key]!;
    final signal = widget.controller.catalog?.signals[key];
    var min = _autoY ? double.infinity : signal?.minimum ?? 0;
    var max = _autoY ? -double.infinity : signal?.maximum ?? 100;
    if (_autoY) {
      for (final point in points) {
        if (point.seconds >= start &&
            point.seconds <= end &&
            point.value != null) {
          if (point.value! < min) min = point.value!;
          if (point.value! > max) max = point.value!;
        }
      }
    }
    if (!min.isFinite || !max.isFinite) {
      for (final point in points) {
        if (point.value != null &&
            point.seconds >= start - 5 &&
            point.seconds <= end + 5) {
          if (point.value! < min) min = point.value!;
          if (point.value! > max) max = point.value!;
        }
      }
      if (!min.isFinite || !max.isFinite) {
        min = 0;
        max = 100;
      }
    }
    final pad = max > min
        ? (max - min) * 0.05
        : (min.abs() * 0.05).clamp(1, double.infinity);
    return (min: min - pad, max: max + pad);
  }

  void _play() {
    if (_playback != null) {
      setState(() {
        _playback!.cancel();
        _playback = null;
      });
      return;
    }
    _cursor ??= _start ?? _fullStart;
    if (_cursor! >= _fullEnd) _cursor = _fullStart;
    _playback = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _cursor = ((_cursor ?? _fullStart) + 0.2 * _playbackSpeed).clamp(
          _fullStart,
          _fullEnd,
        );
        if (_end != null && _start != null && _cursor! > _end!) {
          final span = _end! - _start!;
          _start = (_cursor! - span * 0.2).clamp(_fullStart, _fullEnd - span);
          _end = _start! + span;
        }
        if (_cursor! >= _fullEnd) {
          timer.cancel();
          _playback = null;
        }
      });
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      widget.controller,
      if (widget.analysis != null) widget.analysis!,
    ]),
    builder: (context, _) {
      final dashboard = widget.controller, analysis = widget.analysis;
      final file = analysis?.useFile == true ? analysis?.log : null;
      final token = file;
      if (_source != token) {
        _source = token;
        _start = file == null ? null : analysis?.savedView?.start;
        _end = file == null ? null : analysis?.savedView?.end;
        _cursor = file == null ? null : analysis?.savedView?.cursor;
        _pausedLive = null;
        _request = '';
        _cursorRequest = '';
        _follow = file == null;
        _playback?.cancel();
        _playback = null;
      }
      final traces = file == null ? (_pausedLive ?? _live()) : analysis!.traces;
      if (file != null) {
        _fullStart = file.firstSeconds;
        _fullEnd = file.lastSeconds > file.firstSeconds
            ? file.lastSeconds
            : file.firstSeconds + 1;
      } else {
        final points = traces.values.expand((points) => points).toList();
        _fullStart = points.isEmpty
            ? 0
            : points.map((p) => p.seconds).reduce((a, b) => a < b ? a : b);
        _fullEnd = points.isEmpty
            ? 1
            : points.map((p) => p.seconds).reduce((a, b) => a > b ? a : b);
        if (_fullEnd <= _fullStart) _fullEnd = _fullStart + 1;
      }
      if (_follow || _start == null) {
        _start = file == null
            ? (_fullEnd - _liveSpan).clamp(_fullStart, _fullEnd)
            : _fullStart;
        _end = _fullEnd;
      }
      final start = _start!, end = _end!;
      /*
      Só dá para deslocar quando há parte do tempo fora da tela. Com tudo
      visível, as setas e o Mover ficam desligados e indicam o zoom.
      */
      final folga = (_fullEnd - _fullStart) * .001;
      final temAntes = start > _fullStart + folga;
      final temDepois = end < _fullEnd - folga;
      final cursor = _isLive && _liveCursorOffset != null
          ? (end - _liveCursorOffset!).clamp(start, end)
          : (_cursor ?? end).clamp(start, end);
      if (file != null) {
        analysis!.savedView = (start: start, end: end, cursor: cursor);
      }
      final keys = dashboard.plotSignals;
      _hidden.removeWhere((key) => !keys.contains(key));
      final selected = keys.toSet();
      if (_active == null ||
          !keys.contains(_active) ||
          _hidden.contains(_active)) {
        _active = keys.where((key) => !_hidden.contains(key)).firstOrNull;
      }
      if (file != null && dashboard.catalog != null) {
        final request =
            '${identityHashCode(file)}:${analysis!.channel}:${keys.join(',')}:$start:$end';
        if (_request != request) {
          _request = request;
          _debounce?.cancel();
          _debounce = Timer(
            const Duration(milliseconds: 100),
            () =>
                analysis.buildTraces(dashboard.catalog!, selected, start, end),
          );
        }
        final cursorRequest = '$request:$cursor';
        if (_cursorRequest != cursorRequest) {
          _cursorRequest = cursorRequest;
          _cursorDebounce?.cancel();
          _cursorDebounce = Timer(
            const Duration(milliseconds: 60),
            () => analysis.inspectCursor(dashboard.catalog!, selected, cursor),
          );
        }
      }
      final scales = {
        for (final key in keys) key: _range(key, traces[key] ?? [], start, end),
      };
      bool visible(List<SignalPoint> points) {
        for (var i = 0; i < points.length; i++) {
          final point = points[i];
          if (point.value != null &&
              point.seconds >= start &&
              point.seconds <= end) {
            return true;
          }
          if (i > 0 &&
              point.value != null &&
              points[i - 1].value != null &&
              point.seconds - points[i - 1].seconds <= 5 &&
              points[i - 1].seconds <= end &&
              point.seconds >= start) {
            return true;
          }
        }
        return false;
      }

      final hasPoints = keys
          .where((key) => !_hidden.contains(key))
          .any((key) => visible(traces[key] ?? []));
      final simulation =
          file == null &&
          keys.any((key) => dashboard.reading(key)?.simulation == true);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        file != null
                            ? Icons.insert_drive_file_outlined
                            : Icons.sensors,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          file?.name ??
                              (simulation
                                  ? 'SIMULAÇÃO • gráfico ao vivo'
                                  : 'Gráfico ao vivo'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (analysis != null)
                        IconButton(
                          tooltip: 'Abrir ASC ou BLF',
                          onPressed: analysis.loading
                              ? null
                              : () async {
                                  await analysis.pickAndOpen();
                                },
                          icon: const Icon(Icons.folder_open),
                        ),
                    ],
                  ),
                  if (analysis != null)
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<bool>(
                            key: ValueKey(file != null),
                            initialValue: file != null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Fonte do gráfico',
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: false,
                                child: Text('Ao vivo / simulação'),
                              ),
                              if (analysis.log != null)
                                const DropdownMenuItem(
                                  value: true,
                                  child: Text('Arquivo aberto'),
                                ),
                            ],
                            onChanged: (value) =>
                                analysis.setSource(value ?? false),
                          ),
                        ),
                        if (file != null) ...[
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 110,
                            child: DropdownButtonFormField<int>(
                              key: ValueKey((file, analysis.channel)),
                              initialValue: analysis.channel,
                              decoration: const InputDecoration(
                                labelText: 'Canal',
                              ),
                              items: (file.channelCounts.keys.toList()..sort())
                                  .map(
                                    (channel) => DropdownMenuItem(
                                      value: channel,
                                      child: Text('CAN $channel'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) analysis.setChannel(value);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  if (file != null)
                    Text(
                      '${file.count} frames • ${file.duration.toStringAsFixed(1)} s • análise offline, separada da gravação ao vivo',
                      style: const TextStyle(fontSize: 11),
                    ),
                  if (analysis?.loading == true) ...[
                    LinearProgressIndicator(
                      value: analysis!.progress > 0 ? analysis.progress : null,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            analysis.stage,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        TextButton(
                          onPressed: analysis.cancel,
                          child: const Text('Cancelar abertura'),
                        ),
                      ],
                    ),
                  ],
                  if (analysis?.error != null)
                    Text(
                      analysis!.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: keys.length >= 8 || dashboard.catalog == null
                    ? null
                    : _addSignal,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar sinal'),
              ),
              IconButton(
                tooltip: 'Ampliar tempo',
                onPressed: () => _zoom(0.5),
                icon: const Icon(Icons.zoom_in),
              ),
              IconButton(
                tooltip: 'Reduzir zoom',
                onPressed: () => _zoom(2),
                icon: const Icon(Icons.zoom_out),
              ),
              IconButton(
                tooltip: temAntes
                    ? 'Deslocar para a esquerda'
                    : 'Dê zoom para poder deslocar',
                onPressed: !temAntes
                    ? null
                    : () => _window(
                        start - (end - start) / 4,
                        end - (end - start) / 4,
                        pausar: true,
                      ),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: temDepois
                    ? 'Deslocar para a direita'
                    : 'Dê zoom para poder deslocar',
                onPressed: !temDepois
                    ? null
                    : () => _window(
                        start + (end - start) / 4,
                        end + (end - start) / 4,
                        pausar: true,
                      ),
                icon: const Icon(Icons.chevron_right),
              ),
              IconButton(
                tooltip: 'Ajustar todo o tempo',
                onPressed: () => _window(_fullStart, _fullEnd),
                icon: const Icon(Icons.fit_screen),
              ),
              FilterChip(
                label: const Text('Mover'),
                tooltip: 'Arrastar o gráfico desloca o tempo em vez de medir',
                selected: _pan && (temAntes || temDepois),
                onSelected: !temAntes && !temDepois
                    ? null
                    : (value) => setState(() => _pan = value),
              ),
              FilterChip(
                label: const Text('Auto Y'),
                selected: _autoY,
                onSelected: (value) => setState(() {
                  _autoY = value;
                  _manual.clear();
                }),
              ),
              if (file == null)
                TextButton.icon(
                  onPressed: () => setState(() {
                    if (_pausedLive == null) {
                      _pausedLive = _live();
                      _follow = false;
                      _cursor = cursor;
                    } else {
                      _pausedLive = null;
                      _follow = true;
                      _start = _end = _cursor = null;
                      _liveCursorOffset = null;
                    }
                  }),
                  icon: Icon(
                    _pausedLive == null ? Icons.pause : Icons.play_arrow,
                  ),
                  label: Text(
                    _pausedLive == null ? 'Pausar tela' : 'Retomar ao vivo',
                  ),
                ),
              if (file != null) ...[
                IconButton(
                  tooltip: _playback == null
                      ? 'Reproduzir cursor'
                      : 'Pausar reprodução',
                  onPressed: _play,
                  icon: Icon(
                    _playback == null ? Icons.play_arrow : Icons.pause,
                  ),
                ),
                DropdownButton<double>(
                  value: _playbackSpeed,
                  items: [1.0, 5.0, 10.0]
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text('${v.toInt()}x'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _playbackSpeed = value!),
                ),
              ],
            ],
          ),
          if (analysis?.building == true)
            const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              _plotWidth = (constraints.maxWidth - 78).clamp(
                1,
                double.infinity,
              );
              void cursorAt(double x) => setState(() {
                final value =
                    start +
                    ((x - 62) / _plotWidth).clamp(0.0, 1.0) * (end - start);
                if (_isLive) {
                  _liveCursorOffset = end - value;
                } else {
                  _cursor = value;
                }
              });
              /*
              Roda do mouse em cima do gráfico aproxima ou afasta em vez de
              rolar a página.
              */
              void zoomPelaRoda(PointerSignalEvent event) {
                if (event is! PointerScrollEvent) return;
                GestureBinding.instance.pointerSignalResolver.register(event, (
                  e,
                ) {
                  final rolagem = (e as PointerScrollEvent).scrollDelta.dy;
                  if (rolagem == 0) return;
                  final fator = rolagem > 0 ? 1.2 : 1 / 1.2;
                  final ratio = ((e.localPosition.dx - 62) / _plotWidth).clamp(
                    0.0,
                    1.0,
                  );
                  final span = (end - start) * fator;
                  final center = start + ratio * (end - start);
                  _window(center - ratio * span, center + (1 - ratio) * span);
                });
              }

              // Toque duplo tratado aqui, sem DoubleTapGestureRecognizer,
              // para não disputar o gesto de pinça logo após um toque.
              return ZonaGestosProprios(
                child: Listener(
                  onPointerSignal: zoomPelaRoda,
                  child: GestureDetector(
                    onTapDown: (event) {
                      final now = DateTime.now();
                      if (now.difference(_lastTap) <
                          const Duration(milliseconds: 300)) {
                        _window(_fullStart, _fullEnd);
                      } else {
                        cursorAt(event.localPosition.dx);
                      }
                      _lastTap = now;
                    },
                    onScaleStart: (event) {
                      _gestureStart = start;
                      _gestureEnd = end;
                      _gestureX = event.localFocalPoint.dx;
                    },
                    onScaleUpdate: (event) {
                      if (event.pointerCount >= 2) {
                        final ratio = ((_gestureX - 62) / _plotWidth).clamp(
                          0.0,
                          1.0,
                        );
                        final span =
                            (_gestureEnd - _gestureStart) / event.scale;
                        final center =
                            _gestureStart +
                            ratio * (_gestureEnd - _gestureStart);
                        _window(
                          center - ratio * span,
                          center + (1 - ratio) * span,
                        );
                      } else if (_pan) {
                        final shift =
                            (event.localFocalPoint.dx - _gestureX) /
                            _plotWidth *
                            (_gestureEnd - _gestureStart);
                        _window(
                          _gestureStart - shift,
                          _gestureEnd - shift,
                          pausar: true,
                        );
                      } else {
                        cursorAt(event.localFocalPoint.dx);
                      }
                    },
                    child: SizedBox(
                      height: constraints.maxWidth > 700 ? 420 : 300,
                      width: double.infinity,
                      child: CustomPaint(
                        key: const ValueKey('signal-graph-canvas'),
                        painter: _MultiSignalPainter(
                          traces: {
                            for (final key in keys)
                              if (!_hidden.contains(key))
                                key: traces[key] ?? [],
                          },
                          scales: scales,
                          colors: {for (final key in keys) key: _color(key)},
                          active: _active,
                          steps: {
                            for (final key in keys)
                              if (dashboard
                                      .catalog
                                      ?.signals[key]
                                      ?.choices
                                      .isNotEmpty ==
                                  true)
                                key,
                          },
                          start: start,
                          end: end,
                          cursor: cursor,
                          unit: dashboard.catalog?.signals[_active]?.unit ?? '',
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (!hasPoints)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                keys.isEmpty
                    ? 'Adicione sinais do DBC para começar a comparação.'
                    : keys.every(_hidden.contains)
                    ? 'Todas as curvas estão ocultas. Marque um sinal na legenda para exibi-lo.'
                    : file == null
                    ? 'Aguardando sinais. Ative a simulação ou conecte o ESP32.'
                    : 'Sem dados destes sinais neste canal/intervalo. Confira o canal ou adicione sinais presentes no arquivo.',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          Text(
            'Cursor: ${cursor.toStringAsFixed(3)} s • ${_pan && (temAntes || temDepois) ? 'arraste para deslocar' : 'toque/arraste para medir'} • pinça para zoom',
            style: const TextStyle(fontSize: 11),
          ),
          Slider(
            value: cursor.clamp(start, end),
            min: start,
            max: end,
            label: '${cursor.toStringAsFixed(3)} s',
            onChanged: (value) => setState(() {
              if (_isLive) {
                _liveCursorOffset = end - value;
              } else {
                _cursor = value;
              }
              _playback?.cancel();
              _playback = null;
            }),
          ),
          RangeSlider(
            values: RangeValues(
              start.clamp(_fullStart, _fullEnd),
              end.clamp(_fullStart, _fullEnd),
            ),
            min: _fullStart,
            max: _fullEnd,
            labels: RangeLabels(
              '${start.toStringAsFixed(2)} s',
              '${end.toStringAsFixed(2)} s',
            ),
            onChanged: (value) {
              if (value.end > value.start) {
                _window(value.start, value.end, pausar: true);
              }
            },
          ),
          const Text(
            'Escalas individuais. Toque em um sinal para exibir seu eixo Y; a amplitude visual de unidades diferentes não é diretamente comparável.',
            style: TextStyle(fontSize: 11),
          ),
          for (final key in keys)
            Builder(
              builder: (context) {
                final signal = dashboard.catalog?.signals[key];
                if (signal == null) return const SizedBox.shrink();
                double? value;
                if (file != null) {
                  value = analysis!.cursorSeconds == cursor
                      ? analysis.cursorValues[key]?.value
                      : null;
                } else {
                  for (final point in traces[key] ?? <SignalPoint>[]) {
                    if (point.seconds <= cursor &&
                        cursor - point.seconds <= 5) {
                      value = point.value;
                    }
                  }
                }
                return Card(
                  color: const Color(0xFF111923),
                  margin: const EdgeInsets.only(top: 6),
                  child: InkWell(
                    onTap: () => setState(() {
                      _active = key;
                      _hidden.remove(key);
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            side: const BorderSide(color: Colors.white60),
                            value: !_hidden.contains(key),
                            activeColor: _color(key),
                            onChanged: (visible) => setState(() {
                              if (visible == true) {
                                _hidden.remove(key);
                              } else {
                                _hidden.add(key);
                              }
                            }),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  signal.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _color(key),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${signal.hexId} • ${signal.messageName} • ${signal.unit}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Colors.white70,
                                  ),
                                ),
                                Text(
                                  'Y: ${scales[key]!.min.toStringAsFixed(2)} … ${scales[key]!.max.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            value == null ? '—' : value.toStringAsFixed(2),
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'monospace',
                              fontSize: 13,
                            ),
                          ),
                          PopupMenuButton<String>(
                            iconColor: Colors.white70,
                            tooltip: 'Opções da curva ${signal.name}',
                            onSelected: (action) {
                              if (action == 'remove') {
                                dashboard.removePlotSignal(key);
                              } else if (action == 'axis') {
                                _axis(key);
                              } else if (action == 'auto') {
                                setState(() => _manual.remove(key));
                              } else {
                                dashboard.setPlotColor(
                                  key,
                                  _signalColors[int.parse(action)].toARGB32(),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'axis',
                                child: Text('Escala manual'),
                              ),
                              const PopupMenuItem(
                                value: 'auto',
                                child: Text('Restaurar escala'),
                              ),
                              for (var i = 0; i < _signalColors.length; i++)
                                PopupMenuItem(
                                  value: '$i',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.circle,
                                        color: _signalColors[i],
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        [
                                          'Azul',
                                          'Laranja',
                                          'Verde',
                                          'Amarelo',
                                          'Roxo',
                                          'Rosa',
                                          'Ciano',
                                          'Branco',
                                        ][i],
                                      ),
                                    ],
                                  ),
                                ),
                              const PopupMenuItem(
                                value: 'remove',
                                child: Text('Remover sinal'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      );
    },
  );
}

class _MultiSignalPainter extends CustomPainter {
  final Map<String, List<SignalPoint>> traces;
  final Map<String, ({double min, double max})> scales;
  final Map<String, Color> colors;
  final Set<String> steps;
  final String? active;
  final String unit;
  final double start, end, cursor;
  _MultiSignalPainter({
    required this.traces,
    required this.scales,
    required this.colors,
    required this.steps,
    required this.active,
    required this.unit,
    required this.start,
    required this.end,
    required this.cursor,
  });
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF080C12),
    );
    final rect = Rect.fromLTRB(62, 22, size.width - 16, size.height - 32);
    if (rect.width <= 0 || rect.height <= 0) return;
    void text(
      String value,
      Offset offset,
      Color color, {
      double maxWidth = 60,
    }) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontSize: 10.5,
            color: color,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      painter.paint(canvas, offset);
    }

    final axis = scales[active] ?? (min: 0.0, max: 100.0);
    final axisColor = colors[active] ?? Colors.white70;
    for (var i = 0; i <= 5; i++) {
      final y = rect.top + rect.height * i / 5;
      canvas.drawLine(
        Offset(rect.left, y),
        Offset(rect.right, y),
        Paint()
          ..color = const Color(0xFF263241)
          ..strokeWidth = 0.7,
      );
      text(
        (axis.max - (axis.max - axis.min) * i / 5).toStringAsFixed(1),
        Offset(3, y - 5),
        axisColor,
      );
    }
    text(unit, const Offset(3, 5), axisColor);
    for (var i = 0; i <= 5; i++) {
      final x = rect.left + rect.width * i / 5;
      canvas.drawLine(
        Offset(x, rect.top),
        Offset(x, rect.bottom),
        Paint()
          ..color = const Color(0xFF263241)
          ..strokeWidth = 0.7,
      );
      text(
        (start + (end - start) * i / 5).toStringAsFixed(2),
        Offset(x - 16, rect.bottom + 7),
        Colors.white70,
        maxWidth: 56,
      );
    }
    canvas.save();
    canvas.clipRect(rect);
    for (final trace in traces.entries) {
      final scale = scales[trace.key]!;
      final path = Path();
      SignalPoint? previous;
      Offset xy(SignalPoint point) => Offset(
        rect.left + (point.seconds - start) / (end - start) * rect.width,
        rect.bottom -
            ((point.value! - scale.min) / (scale.max - scale.min)).clamp(
                  0.0,
                  1.0,
                ) *
                rect.height,
      );
      for (final point in trace.value) {
        if (point.value == null) {
          previous = null;
          continue;
        }
        final current = xy(point);
        if (previous == null || point.seconds - previous.seconds > 5) {
          path.moveTo(current.dx, current.dy);
        } else {
          if (steps.contains(trace.key)) {
            final last = xy(previous);
            path.lineTo(current.dx, last.dy);
          }
          path.lineTo(current.dx, current.dy);
        }
        if (trace.value.length == 1) {
          canvas.drawCircle(current, 2, Paint()..color = colors[trace.key]!);
        }
        previous = point;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors[trace.key]!
          ..style = PaintingStyle.stroke
          ..strokeWidth = trace.key == active ? 2 : 1.4,
      );
    }
    final x = rect.left + (cursor - start) / (end - start) * rect.width;
    canvas.drawLine(
      Offset(x, rect.top),
      Offset(x, rect.bottom),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MultiSignalPainter old) => true;
}
