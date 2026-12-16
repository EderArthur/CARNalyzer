part of '../main.dart';

class PaginaTelemetria extends StatefulWidget {
  final bool connected;
  final String brand;
  final String model;
  final String year;
  final bool isDarkMode;
  final bool isRecording;
  final int recordingSeconds;
  final Esp32Telemetry? telemetry;
  final DashboardController? dashboard;
  final LogAnalysisController? analysis;

  /// Painel de instrumentos escolhido no Modo Painel, para o modo Simples.
  final TemaPainel? temaSimples;
  final VoidCallback onOpenLogs;
  final void Function(EntradaLog log) onLogRecorded;
  final VoidCallback? onToggleRecording;
  final void Function(bool isRecording, int sessionSeconds)?
  onRecordingStateChanged;

  const PaginaTelemetria({
    super.key,
    required this.connected,
    required this.brand,
    required this.model,
    required this.year,
    required this.isDarkMode,
    this.isRecording = false,
    this.recordingSeconds = 0,
    this.telemetry,
    this.dashboard,
    this.analysis,
    this.temaSimples,
    required this.onOpenLogs,
    required this.onLogRecorded,
    this.onToggleRecording,
    this.onRecordingStateChanged,
  });

  @override
  State<PaginaTelemetria> createState() => _PaginaTelemetriaState();
}

class _PaginaTelemetriaState extends State<PaginaTelemetria> {
  bool isRecording = false;
  int sessionSeconds = 0;
  Timer? _sessionTimer;
  double speedValue = 0;
  double rpmValue = 0;
  double odometerValue = 0;
  double waterTempValue = 0;
  double batteryValue = 0;

  String _formatSession(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedSession => _formatSession(sessionSeconds);

  void _alternarGravacao() {
    if (widget.onToggleRecording != null) {
      widget.onToggleRecording!.call();
      return;
    }

    if (isRecording) {
      _sessionTimer?.cancel();
      _sessionTimer = null;
      setState(() {
        isRecording = false;
        speedValue = 0;
        rpmValue = 0;
        odometerValue = 0;
        waterTempValue = 0;
        batteryValue = 0;
      });
      widget.onRecordingStateChanged?.call(false, sessionSeconds);
      widget.onLogRecorded(_criarEntradaLog());
      return;
    }

    setState(() {
      sessionSeconds = 0;
      isRecording = true;
      speedValue = 0;
      rpmValue = 0;
      odometerValue = 0;
      waterTempValue = 0;
      batteryValue = 0;
    });
    widget.onRecordingStateChanged?.call(true, sessionSeconds);

    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        sessionSeconds += 1;
      });
      widget.onRecordingStateChanged?.call(true, sessionSeconds);
    });
  }

  @override
  void didUpdateWidget(covariant PaginaTelemetria oldWidget) {
    super.didUpdateWidget(oldWidget);

    final recordingChanged = oldWidget.isRecording != widget.isRecording;
    final secondsChanged =
        oldWidget.recordingSeconds != widget.recordingSeconds;

    if (recordingChanged || secondsChanged) {
      setState(() {
        isRecording = widget.isRecording;
        sessionSeconds = widget.recordingSeconds;

        if (widget.isRecording) {
          speedValue = 0;
          rpmValue = 0;
          odometerValue = 0;
          waterTempValue = 0;
          batteryValue = 0;
        } else {
          speedValue = 0;
          rpmValue = 0;
          odometerValue = 0;
          waterTempValue = 0;
          batteryValue = 0;
        }
      });
    }
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }

  EntradaLog _criarEntradaLog() {
    final now = DateTime.now().toLocal();
    final formattedTime =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} • ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return EntradaLog(
      vehicle: '${widget.brand} ${widget.model}',
      durationSeconds: sessionSeconds,
      timestamp: formattedTime,
      summary: widget.connected
          ? 'Sessão gravada com telemetria BLE ativa'
          : 'Sessão gravada sem conexão BLE',
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = widget.dashboard;
    final conteudo = dashboard == null
        ? _buildTelemetry(context)
        : AnimatedBuilder(
            animation: dashboard,
            builder: (context, _) => _buildTelemetry(context),
          );
    // Sem seleção de texto aqui: assim o arrasto horizontal troca de aba em vez
    // de iniciar uma seleção. São valores ao vivo, não há o que copiar.
    return SelectionContainer.disabled(child: conteudo);
  }

  Widget _buildTelemetry(BuildContext context) {
    final isLight = !widget.isDarkMode;
    final panelColor = isLight
        ? CoresAplicacao.lightSurface
        : CoresAplicacao.surface;
    final panelColor2 = isLight
        ? CoresAplicacao.lightSurface2
        : CoresAplicacao.surface2;
    final borderColor = isLight
        ? CoresAplicacao.lightBorder
        : CoresAplicacao.border;
    final textColor = isLight ? CoresAplicacao.lightText : CoresAplicacao.text;
    final mutedColor = isLight
        ? CoresAplicacao.lightMuted
        : CoresAplicacao.muted;
    final vehicleLabel = '${widget.brand} ${widget.model}';
    final recordingActive = widget.onToggleRecording != null
        ? widget.isRecording
        : isRecording;
    final effectiveSessionSeconds = widget.onToggleRecording != null
        ? widget.recordingSeconds
        : sessionSeconds;
    final accentColor = recordingActive
        ? CoresAplicacao.red
        : CoresAplicacao.green;
    final buttonText = recordingActive ? 'PARAR' : 'INICIAR';
    final displayedSpeed = widget.telemetry != null || widget.connected
        ? widget.telemetry?.speedKmh ?? 0
        : speedValue;
    final displayedRpm = widget.telemetry != null || widget.connected
        ? widget.telemetry?.rpm ?? 0
        : rpmValue;
    final displayedOdometer = widget.telemetry != null || widget.connected
        ? widget.telemetry?.odometerKm ?? 0
        : odometerValue;
    final displayedCoolantTemp = widget.telemetry != null || widget.connected
        ? widget.telemetry?.coolantTempC ?? 0
        : waterTempValue;
    final displayedBattery = widget.telemetry != null || widget.connected
        ? widget.telemetry?.batteryVoltage ?? 0
        : batteryValue;
    final speedProgress = widget.telemetry != null || widget.connected
        ? (displayedSpeed / 180).clamp(0.0, 1.0)
        : recordingActive
        ? 0.0
        : 0.0;
    final rpmProgress = widget.telemetry != null || widget.connected
        ? (displayedRpm / 8000).clamp(0.0, 1.0)
        : recordingActive
        ? 0.0
        : 0.0;

    final wideContent =
        widget.dashboard?.mode == DashboardMode.expert &&
        widget.dashboard?.expertGraph == true;
    return ConteudoPagina(
      maxWidth: wideContent ? double.infinity : 640,
      child: Builder(
        builder: (context) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CabecalhoPagina(
                title: 'Telemetria',
                subtitle: widget.connected
                    ? '$vehicleLabel ${widget.year} • ESP32 conectado'
                    : '$vehicleLabel ${widget.year} • ESP32 desconectado',
                badge: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TextButton.icon(
                      onPressed: widget.onOpenLogs,
                      icon: const Icon(Icons.list_alt_outlined, size: 16),
                      label: const Text(
                        'LOGS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: isLight
                            ? CoresAplicacao.primaryBlue
                            : CoresAplicacao.orange,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                    SeloStatus(
                      text: widget.connected ? 'BLE OK' : 'BLE OFF',
                      color: widget.connected
                          ? CoresAplicacao.blue
                          : CoresAplicacao.red,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (widget.dashboard != null) ...[
                ConfigurableTelemetryDashboard(
                  analysis: widget.analysis,
                  controller: widget.dashboard!,
                  isDarkMode: widget.isDarkMode,
                  temaSimples: widget.temaSimples,
                ),
                const SizedBox(height: 12),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: CartaoMedidor(
                        label: 'VELOCIDADE',
                        available:
                            widget.telemetry?.hasSignal('speedKmh') ?? false,
                        value: displayedSpeed,
                        unit: 'KM/H',
                        color: CoresAplicacao.orange,
                        progress: speedProgress,
                        isDarkMode: widget.isDarkMode,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CartaoMedidor(
                        label: 'RPM MOTOR',
                        available: widget.telemetry?.hasSignal('rpm') ?? false,
                        value: displayedRpm,
                        unit: 'RPM',
                        color: CoresAplicacao.yellow,
                        progress: rpmProgress,
                        isDarkMode: widget.isDarkMode,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: panelColor,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'HODÔMETRO TOTAL',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextoNumericoAnimado(
                        value: displayedOdometer,
                        available:
                            widget.telemetry?.hasSignal('odometerKm') ?? false,
                        decimals: 0,
                        style: TextStyle(
                          color: isLight
                              ? CoresAplicacao.primaryBlue
                              : CoresAplicacao.yellow,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        formatter: (value) =>
                            '${value.toInt().toString().padLeft(6, '0')} km',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CartaoMetrica(
                        title: 'TEMPERATURA ÁGUA',
                        available:
                            widget.telemetry?.hasSignal('coolantTempC') ??
                            false,
                        value: displayedCoolantTemp,
                        unit: '°C',
                        isDarkMode: widget.isDarkMode,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CartaoMetrica(
                        title: 'VOLTAGEM BATERIA',
                        available:
                            widget.telemetry?.hasSignal('batteryVoltage') ??
                            false,
                        value: displayedBattery,
                        unit: 'V',
                        isDarkMode: widget.isDarkMode,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                decoration: BoxDecoration(
                  color: recordingActive
                      ? CoresAplicacao.red.withValues(alpha: .08)
                      : panelColor2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: recordingActive
                        ? CoresAplicacao.red.withValues(alpha: .5)
                        : borderColor,
                  ),
                ),
                child: Row(
                  children: [
                    PontoStatus(
                      color: accentColor,
                      size: 12,
                      glow: recordingActive,
                      lit: !recordingActive || effectiveSessionSeconds.isEven,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gravação de Logs',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Sessão: ${_formatSession(effectiveSessionSeconds)}',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _alternarGravacao,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(110, 42),
                      ),
                      icon: Icon(
                        recordingActive
                            ? Icons.stop_rounded
                            : Icons.fiber_manual_record,
                        size: 18,
                      ),
                      label: Text(
                        buttonText,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class TextoNumericoAnimado extends StatefulWidget {
  final bool available;
  final double value;
  final int decimals;
  final TextStyle style;
  final String Function(double value)? formatter;

  const TextoNumericoAnimado({
    super.key,
    this.available = true,
    required this.value,
    this.decimals = 0,
    required this.style,
    this.formatter,
  });

  @override
  State<TextoNumericoAnimado> createState() => _TextoNumericoAnimadoState();
}

class _TextoNumericoAnimadoState extends State<TextoNumericoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;

  String _formatValue(double value) {
    final text = value.toStringAsFixed(widget.decimals);
    if (widget.formatter != null) {
      return widget.formatter!(value);
    }

    if (widget.decimals == 0) {
      return text;
    }

    return text
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animation = AlwaysStoppedAnimation(widget.value);
  }

  @override
  void didUpdateWidget(covariant TextoNumericoAnimado oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.value != widget.value) {
      _animation = Tween<double>(
        begin: oldWidget.value,
        end: widget.value,
      ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(_controller);
      _controller
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.available) return Text('—', style: widget.style);
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Text(_formatValue(_animation.value), style: widget.style);
      },
    );
  }
}

class CartaoMedidor extends StatelessWidget {
  final int decimals;
  final bool available;
  final String label;
  final double value;
  final String unit;
  final Color color;
  final double progress;
  final bool isDarkMode;

  /// Cores do painel escolhido. Nulo usa as cores do app.
  final TemaPainel? tema;

  const CartaoMedidor({
    super.key,
    this.decimals = 0,
    this.available = true,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.progress,
    required this.isDarkMode,
    this.tema,
  });

  @override
  Widget build(BuildContext context) {
    final tema = this.tema;
    final isLight = !isDarkMode && tema == null;
    final background =
        tema?.superficie ??
        (isLight ? CoresAplicacao.lightSurface : CoresAplicacao.surface);
    final border =
        tema?.borda ??
        (isLight ? CoresAplicacao.lightBorder : CoresAplicacao.border);
    final textColor =
        tema?.texto ??
        (isLight ? CoresAplicacao.lightText : CoresAplicacao.text);
    final mutedColor =
        tema?.suave ??
        (isLight ? CoresAplicacao.lightMuted : CoresAplicacao.muted);
    final baseColor =
        tema?.fundo ??
        (isLight ? CoresAplicacao.lightBorder : const Color(0xFF242429));

    return Container(
      height: 170,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          SizedBox(
            width: 110,
            height: 110,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, animatedProgress, _) {
                return CustomPaint(
                  painter: PintorMedidor(
                    color: color,
                    progress: animatedProgress,
                    baseColor: baseColor,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextoNumericoAnimado(
                          decimals: decimals,
                          available: available,
                          value: value,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            fontFamily: tema?.fonte,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          unit,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .5,
            ),
          ),
        ],
      ),
    );
  }
}

class PintorMedidor extends CustomPainter {
  final Color color;
  final double progress;
  final Color baseColor;

  PintorMedidor({
    required this.color,
    required this.progress,
    required this.baseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 7;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final base = Paint()
      ..color = baseColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    final active = Paint()
      ..shader = SweepGradient(
        startAngle: 2.35,
        endAngle: 2.35 + 4.72,
        colors: [color.withValues(alpha: .55), color],
        transform: const GradientRotation(0),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 2.35, 4.72, false, base);
    if (progress > 0) {
      final glow = Paint()
        ..color = color.withValues(alpha: .25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawArc(rect, 2.35, 4.72 * progress, false, glow);
    }
    canvas.drawArc(rect, 2.35, 4.72 * progress, false, active);
  }

  @override
  bool shouldRepaint(covariant PintorMedidor oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.baseColor != baseColor;
}

class CartaoMetrica extends StatelessWidget {
  final bool available;
  final String title;
  final double value;
  final String unit;
  final bool isDarkMode;

  const CartaoMetrica({
    super.key,
    this.available = true,
    required this.title,
    required this.value,
    required this.unit,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = !isDarkMode;
    final background = isLight
        ? CoresAplicacao.lightSurface
        : CoresAplicacao.surface;
    final borderColor = isLight
        ? CoresAplicacao.lightBorder
        : CoresAplicacao.border;
    final textColor = isLight ? CoresAplicacao.lightText : CoresAplicacao.text;
    final mutedColor = isLight
        ? CoresAplicacao.lightMuted
        : CoresAplicacao.muted;
    final decimals = unit == 'V' ? 1 : 0;

    return Container(
      height: 104,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: mutedColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TextoNumericoAnimado(
                available: available,
                value: value,
                decimals: decimals,
                style: TextStyle(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  unit,
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.circle,
                color: available ? CoresAplicacao.green : mutedColor,
                size: 8,
              ),
              const SizedBox(width: 5),
              Text(
                available ? 'Sinal recebido' : 'Sem sinal',
                style: TextStyle(color: mutedColor, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
