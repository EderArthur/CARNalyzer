part of '../main.dart';

/// Painel de instrumentos em tela cheia e alto contraste. Mostra três
/// mostradores circulares (velocímetro, conta-giros e temperatura) mais a
/// bateria e o hodômetro, para ver tudo de longe.
class ModoDirecao extends StatefulWidget {
  final Esp32Telemetry? telemetry;
  final String statusText;
  final Color statusColor;
  final VoidCallback onSair;

  const ModoDirecao({
    super.key,
    required this.telemetry,
    required this.statusText,
    required this.statusColor,
    required this.onSair,
  });

  @override
  State<ModoDirecao> createState() => _ModoDirecaoState();
}

class _ModoDirecaoState extends State<ModoDirecao> {
  double _velMax = 0;
  double _rpmMax = 0;

  @override
  void initState() {
    super.initState();
    _registrarPicos(widget.telemetry);
  }

  @override
  void didUpdateWidget(ModoDirecao oldWidget) {
    super.didUpdateWidget(oldWidget);
    _registrarPicos(widget.telemetry);
  }

  void _registrarPicos(Esp32Telemetry? d) {
    if (d == null) return;
    final v = d.speedKmh;
    final r = d.rpm.toDouble();
    if (v > _velMax) _velMax = v;
    if (r > _rpmMax) _rpmMax = r;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.telemetry;
    final tem = d != null;
    final speed = d?.speedKmh ?? 0;
    final rpm = d?.rpm ?? 0;
    final temp = d?.coolantTempC ?? 0;

    final velocimetro = _Roda(
      titulo: 'VELOCIDADE',
      valor: tem ? speed.toStringAsFixed(0) : '--',
      unidade: 'km/h',
      progresso: (speed / 200).clamp(0.0, 1.0),
      cor: const Color(0xFF28E06A),
      grande: true,
      cfg: const _CfgRoda(
        minTick: 0,
        maxTick: 200,
        passoTick: 20,
        passoNum: 40,
      ),
    );
    final contaGiros = _Roda(
      titulo: 'RPM × 1000',
      valor: tem ? (rpm / 1000).toStringAsFixed(1) : '--',
      unidade: '',
      progresso: (rpm / 8000).clamp(0.0, 1.0),
      cor: rpm >= 6200 ? const Color(0xFFFF3B3B) : const Color(0xFFFF8A1E),
      redline: 0.75,
      gradiente: const [
        Color(0xFF28E06A),
        Color(0xFFFFC400),
        Color(0xFFFF8A1E),
        Color(0xFFFF3B3B),
      ],
      cfg: const _CfgRoda(minTick: 0, maxTick: 8, passoTick: 1, passoNum: 2),
    );
    final temperatura = _Roda(
      titulo: 'ÁGUA',
      valor: tem ? temp.toStringAsFixed(0) : '--',
      unidade: '°C',
      progresso: ((temp - 40) / 80).clamp(0.0, 1.0),
      cor: _corTemp(temp),
      cfg: const _CfgRoda(
        minTick: 40,
        maxTick: 120,
        passoTick: 20,
        passoNum: 40,
      ),
    );
    final rodape = _Rodape(
      bateria: tem ? (d.batteryVoltage).toStringAsFixed(1) : '--',
      hodometro: tem ? (d.odometerKm).toStringAsFixed(0) : '--',
      corBateria: _corBateria(d?.batteryVoltage ?? 0),
    );
    final picos = _FaixaPicos(
      velMax: tem ? _velMax.toStringAsFixed(0) : '--',
      rpmMax: tem ? (_rpmMax / 1000).toStringAsFixed(1) : '--',
    );
    final rodapeCompleto = Column(
      mainAxisSize: MainAxisSize.min,
      children: [picos, const SizedBox(height: 8), rodape],
    );

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            children: [
              _TopoDirecao(
                statusText: widget.statusText,
                statusColor: widget.statusColor,
                onSair: widget.onSair,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final paisagem = c.maxWidth > c.maxHeight;
                    if (paisagem) {
                      return Column(
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(flex: 4, child: contaGiros),
                                Expanded(flex: 5, child: velocimetro),
                                Expanded(flex: 4, child: temperatura),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          rodapeCompleto,
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(flex: 5, child: velocimetro),
                        const SizedBox(height: 8),
                        Expanded(
                          flex: 3,
                          child: Row(
                            children: [
                              Expanded(child: contaGiros),
                              const SizedBox(width: 12),
                              Expanded(child: temperatura),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        rodapeCompleto,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopoDirecao extends StatelessWidget {
  final String statusText;
  final Color statusColor;
  final VoidCallback onSair;

  const _TopoDirecao({
    required this.statusText,
    required this.statusColor,
    required this.onSair,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            statusText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFBFC4CC),
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: .5,
            ),
          ),
        ),
        IconButton(
          onPressed: onSair,
          iconSize: 30,
          tooltip: 'Sair do Modo Painel',
          icon: const Icon(Icons.close, color: Color(0xFFBFC4CC)),
        ),
      ],
    );
  }
}

class _CfgRoda {
  final double minTick;
  final double maxTick;
  final double passoTick;
  final double passoNum;

  const _CfgRoda({
    required this.minTick,
    required this.maxTick,
    required this.passoTick,
    required this.passoNum,
  });
}

class _Roda extends StatelessWidget {
  final String titulo;
  final String valor;
  final String unidade;
  final double progresso;
  final Color cor;
  final _CfgRoda cfg;
  final bool grande;
  final double? redline;
  final List<Color>? gradiente;

  const _Roda({
    required this.titulo,
    required this.valor,
    required this.unidade,
    required this.progresso,
    required this.cor,
    required this.cfg,
    this.grande = false,
    this.redline,
    this.gradiente,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final lado = math.min(c.maxWidth, c.maxHeight);
        return Center(
          child: SizedBox(
            width: lado,
            height: lado,
            child: CustomPaint(
              painter: _PinturaRoda(
                progresso: progresso,
                cor: cor,
                cfg: cfg,
                redline: redline,
                gradiente: gradiente,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      valor,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: lado * (grande ? 0.26 : 0.22),
                        height: 1,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (unidade.isNotEmpty)
                      Text(
                        unidade,
                        style: TextStyle(
                          color: const Color(0xFF9AA0AA),
                          fontSize: lado * 0.065,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    SizedBox(height: lado * 0.03),
                    Text(
                      titulo,
                      style: TextStyle(
                        color: const Color(0xFF7D828C),
                        fontSize: lado * 0.05,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PinturaRoda extends CustomPainter {
  final double progresso;
  final Color cor;
  final _CfgRoda cfg;
  final double? redline;
  final List<Color>? gradiente;

  const _PinturaRoda({
    required this.progresso,
    required this.cor,
    required this.cfg,
    this.redline,
    this.gradiente,
  });

  static const double _inicio = 2.35;
  static const double _varredura = 4.72;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raio = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: centro, radius: raio);

    canvas.drawArc(
      rect,
      _inicio,
      _varredura,
      false,
      Paint()
        ..color = const Color(0xFF14161B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );

    if (redline != null) {
      canvas.drawArc(
        rect,
        _inicio + _varredura * redline!,
        _varredura * (1 - redline!),
        false,
        Paint()
          ..color = const Color(0x55FF3B3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );
    }

    final nTicks = ((cfg.maxTick - cfg.minTick) / cfg.passoTick).round();
    final cadaNum = (cfg.passoNum / cfg.passoTick).round();
    for (var k = 0; k <= nTicks; k++) {
      final frac = k / nTicks;
      final ang = _inicio + _varredura * frac;
      final dir = Offset(math.cos(ang), math.sin(ang));
      final numerado = k % cadaNum == 0 || k == nTicks;
      canvas.drawLine(
        centro + dir * (raio - 2),
        centro + dir * (raio - (numerado ? 16 : 10)),
        Paint()
          ..color = numerado ? const Color(0xFFBFC4CC) : const Color(0xFF3A3E47)
          ..strokeWidth = numerado ? 3 : 2
          ..strokeCap = StrokeCap.round,
      );
      if (numerado) {
        final valor = cfg.minTick + k * cfg.passoTick;
        final tp = TextPainter(
          text: TextSpan(
            text: valor.toStringAsFixed(0),
            style: TextStyle(
              color: const Color(0xFF9AA0AA),
              fontSize: raio * 0.11,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final pos =
            centro + dir * (raio - 30) - Offset(tp.width / 2, tp.height / 2);
        tp.paint(canvas, pos);
      }
    }

    final p = progresso.clamp(0.0, 1.0);
    if (p > 0) {
      canvas.drawArc(
        rect,
        _inicio,
        _varredura * p,
        false,
        Paint()
          ..color = cor.withValues(alpha: .25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      final arco = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round;
      final grad = gradiente;
      if (grad != null) {
        arco.shader = SweepGradient(
          startAngle: _inicio,
          endAngle: _inicio + _varredura,
          colors: grad,
          transform: const GradientRotation(0),
        ).createShader(rect);
      } else {
        arco.color = cor;
      }
      canvas.drawArc(rect, _inicio, _varredura * p, false, arco);
    }
  }

  @override
  bool shouldRepaint(covariant _PinturaRoda old) =>
      old.progresso != progresso || old.cor != cor || old.redline != redline;
}

class _Rodape extends StatelessWidget {
  final String bateria;
  final String hodometro;
  final Color corBateria;

  const _Rodape({
    required this.bateria,
    required this.hodometro,
    required this.corBateria,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LeituraPequena(
            rotulo: 'BATERIA',
            valor: bateria,
            unidade: 'V',
            cor: corBateria,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _LeituraPequena(
            rotulo: 'HODÔMETRO',
            valor: hodometro,
            unidade: 'km',
            cor: const Color(0xFFBFC4CC),
          ),
        ),
      ],
    );
  }
}

class _LeituraPequena extends StatelessWidget {
  final String rotulo;
  final String valor;
  final String unidade;
  final Color cor;

  const _LeituraPequena({
    required this.rotulo,
    required this.valor,
    required this.unidade,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0E13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1C1F27)),
      ),
      child: Row(
        children: [
          Text(
            rotulo,
            style: const TextStyle(
              color: Color(0xFF7D828C),
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const Spacer(),
          Text(
            valor,
            style: TextStyle(
              color: cor,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            unidade,
            style: const TextStyle(
              color: Color(0xFF7D828C),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

Color _corTemp(double c) => c >= 110
    ? const Color(0xFFFF3B3B)
    : c >= 100
    ? const Color(0xFFFFC400)
    : c < 70
    ? const Color(0xFF2BA8FF)
    : const Color(0xFF28E06A);

Color _corBateria(double v) =>
    (v > 0 && v < 11.8) ? const Color(0xFFFF3B3B) : const Color(0xFF28E06A);

class _FaixaPicos extends StatelessWidget {
  final String velMax;
  final String rpmMax;

  const _FaixaPicos({required this.velMax, required this.rpmMax});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _pico('PICO VEL', velMax, 'km/h')),
        const SizedBox(width: 12),
        Expanded(child: _pico('PICO RPM', rpmMax, '× 1000')),
      ],
    );
  }

  Widget _pico(String rotulo, String valor, String unidade) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0B0F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF17191F)),
      ),
      child: Row(
        children: [
          Text(
            rotulo,
            style: const TextStyle(
              color: Color(0xFF6C7078),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const Spacer(),
          Text(
            valor,
            style: const TextStyle(
              color: Color(0xFFD7DBE2),
              fontSize: 18,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            unidade,
            style: const TextStyle(
              color: Color(0xFF6C7078),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
