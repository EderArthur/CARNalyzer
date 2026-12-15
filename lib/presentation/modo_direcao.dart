part of '../main.dart';

/// Painel de instrumentos em tela cheia e alto contraste. Mostra três
/// mostradores circulares (velocímetro, conta-giros e temperatura) mais a
/// bateria e o hodômetro, para ver tudo de longe.
class ModoDirecao extends StatefulWidget {
  final Esp32Telemetry? telemetry;
  final String statusText;
  final Color statusColor;
  final VoidCallback onSair;

  /// Automático (painel do veículo), painel padrão ou um estilo da galeria.
  final EscolhaPainel escolha;
  final ValueChanged<EscolhaPainel> onEscolhaChanged;

  /// Veículo da tela Veículo: nome do carro, versão e ano.
  final String? marca, versao, ano;

  /// Painéis montados pela pessoa (até 3).
  final List<PainelMontado> paineisMontados;
  final ValueChanged<List<PainelMontado>>? onPaineisMontadosChanged;

  /*
  Os 27 estilos, o montador e os painéis próprios só aparecem no modo
  Entusiasta Automotivo. Fora dele a galeria fica com Automático e Padrão.
  */
  final bool modoEntusiasta;

  const ModoDirecao({
    super.key,
    required this.telemetry,
    required this.statusText,
    required this.statusColor,
    required this.onSair,
    this.escolha = const EscolhaPainel.automatico(),
    required this.onEscolhaChanged,
    this.marca,
    this.versao,
    this.ano,
    this.paineisMontados = const [],
    this.onPaineisMontadosChanged,
    this.modoEntusiasta = true,
  });

  @override
  State<ModoDirecao> createState() => _ModoDirecaoState();
}

/// Luzes do protocolo de telemetria e o símbolo correspondente no painel.
const _luzesDoPainel = {
  'leftTurn': IndicadorPainel.setaEsquerda,
  'rightTurn': IndicadorPainel.setaDireita,
  'positionLights': IndicadorPainel.luzesPosicao,
  'lowBeam': IndicadorPainel.farolBaixo,
  'highBeam': IndicadorPainel.farolAlto,
  'charging': IndicadorPainel.sistemaCarga,
  'oilPressure': IndicadorPainel.pressaoOleo,
  'brake': IndicadorPainel.sistemaFreio,
  'airbag': IndicadorPainel.airbag,
  'checkEngine': IndicadorPainel.injecao,
};

/*
Traduz a telemetria recebida para as leituras do painel. Sinal que a fonte
não mandou fica nulo, e o painel trata como ausente.
*/
LeituraPainel leituraDoPainel(Esp32Telemetry? d) {
  if (d == null) return const LeituraPainel();
  double? valor(String sinal, double? atual) =>
      d.hasSignal(sinal) && atual != null && atual.isFinite ? atual : null;
  return LeituraPainel(
    velocidade: valor('speedKmh', d.speedKmh),
    rpm: valor('rpm', d.rpm),
    temperatura: valor('coolantTempC', d.coolantTempC),
    bateria: valor('batteryVoltage', d.batteryVoltage),
    hodometro: valor('odometerKm', d.odometerKm),
    marcha: d.hasSignal('gear') ? d.gear : null,
    combustivelPercentual: valor('fuelPercent', d.fuelPercent),
    cargaPercentual: valor('chargePercent', d.chargePercent),
    autonomiaKm: valor('rangeKm', d.rangeKm),
    parcialKm: valor('tripKm', d.tripKm),
    consumoMedioKmL: valor('avgEconomyKmL', d.avgEconomyKmL),
    consumoEletricoKwh100Km: valor('avgEnergyKwh100Km', d.avgEnergyKwh100Km),
    pressaoOleoBar: valor('oilPressureBar', d.oilPressureBar),
    pressaoTurboBar: valor('boostBar', d.boostBar),
    mensagemPainel: d.clusterMessage,
    indicadores: {
      for (final MapEntry(key: luz, value: acesa) in d.lights.entries)
        if (_luzesDoPainel[luz] case final indicador?) indicador: acesa,
    },
  );
}

/*
Escolha do Modo Painel. Fica salva como 'auto', 'padrao', o nome do
estilo ou 'meu:N' para o painel montado nº N.
*/
class EscolhaPainel {
  const EscolhaPainel.automatico()
    : automatico = true,
      estilo = null,
      montado = null;
  const EscolhaPainel.padrao()
    : automatico = false,
      estilo = null,
      montado = null;
  const EscolhaPainel.estilo(EstiloPainel this.estilo)
    : automatico = false,
      montado = null;
  const EscolhaPainel.montado(int this.montado)
    : automatico = false,
      estilo = null;

  final bool automatico;
  final EstiloPainel? estilo;
  final int? montado;

  String get nomeSalvo => automatico
      ? 'auto'
      : montado != null
      ? 'meu:$montado'
      : estilo?.name ?? 'padrao';

  static EscolhaPainel ler(String? salvo) {
    if (salvo == 'padrao') return const EscolhaPainel.padrao();
    if (salvo != null && salvo.startsWith('meu:')) {
      final indice = int.tryParse(salvo.substring(4));
      if (indice != null && indice >= 0) return EscolhaPainel.montado(indice);
    }
    final estilo = EstiloPainel.values.asNameMap()[salvo];
    return estilo == null
        ? const EscolhaPainel.automatico()
        : EscolhaPainel.estilo(estilo);
  }

  @override
  bool operator ==(Object other) =>
      other is EscolhaPainel &&
      other.automatico == automatico &&
      other.estilo == estilo &&
      other.montado == montado;

  @override
  int get hashCode => Object.hash(automatico, estilo, montado);
}

/// Pedido da galeria para criar (índice nulo) ou editar um painel montado.
class _EditarPainel {
  const _EditarPainel(this.indice);
  final int? indice;
}

class _ModoDirecaoState extends State<ModoDirecao> {
  double _velMax = 0;
  double _rpmMax = 0;

  /// Últimas leituras de velocidade, usadas pelos painéis com gráfico.
  final List<double?> _historico = [];
  static const _tamanhoHistorico = 90;

  @override
  void initState() {
    super.initState();
    _registrarPicos(widget.telemetry);
    _registrarHistorico(widget.telemetry);
  }

  @override
  void didUpdateWidget(ModoDirecao oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(widget.telemetry, oldWidget.telemetry)) return;
    _registrarPicos(widget.telemetry);
    _registrarHistorico(widget.telemetry);
  }

  void _registrarHistorico(Esp32Telemetry? d) {
    if (d == null) return;
    _historico.add(d.hasSignal('speedKmh') ? d.speedKmh : null);
    if (_historico.length > _tamanhoHistorico) _historico.removeAt(0);
  }

  Future<void> _escolherEstilo() async {
    final resposta = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0C0E13),
      builder: (context) => _GaleriaEstilos(
        atual: widget.escolha,
        perfil: PerfilPainelVeiculo.paraModelo(widget.marca),
        versao: widget.versao,
        ano: widget.ano,
        paineisMontados: widget.paineisMontados,
        modoEntusiasta: widget.modoEntusiasta,
      ),
    );
    if (!mounted) return;
    if (resposta is EscolhaPainel) widget.onEscolhaChanged(resposta);
    if (resposta is _EditarPainel) await _abrirMontador(resposta.indice);
  }

  Future<void> _abrirMontador(int? indice) async {
    final lista = widget.paineisMontados;
    final editando = indice != null && indice < lista.length;
    final inicial = editando
        ? lista[indice]
        : PainelMontado(
            nome: 'Meu painel ${lista.length + 1}',
            base: EstiloPainel.giroCentral,
          );
    final resultado = await Navigator.of(context).push<_ResultadoMontador>(
      MaterialPageRoute(
        builder: (_) => MontadorPainel(inicial: inicial, podeApagar: editando),
      ),
    );
    if (resultado == null || !mounted) return;
    final nova = [...lista];
    if (resultado.apagar) {
      if (!editando) return;
      nova.removeAt(indice);
      widget.onPaineisMontadosChanged?.call(nova);
      final atual = widget.escolha.montado;
      if (atual == indice) {
        widget.onEscolhaChanged(const EscolhaPainel.automatico());
      } else if (atual != null && atual > indice) {
        widget.onEscolhaChanged(EscolhaPainel.montado(atual - 1));
      }
      return;
    }
    final painel = resultado.painel!;
    if (editando) {
      nova[indice] = painel;
    } else {
      nova.add(painel);
    }
    widget.onPaineisMontadosChanged?.call(nova);
    widget.onEscolhaChanged(
      EscolhaPainel.montado(editando ? indice : nova.length - 1),
    );
  }

  Widget _painelVeiculo(PerfilPainelVeiculo perfil) => _AjusteTela(
    key: ValueKey('veiculo-${perfil.name}'),
    child: PainelVeiculo(
      perfil: perfil,
      leitura: leituraDoPainel(widget.telemetry),
      versao: widget.versao,
      ano: widget.ano,
    ),
  );

  Widget _painelMontado(PainelMontado montado, int indice) => _AjusteTela(
    key: ValueKey('montado-$indice-${montado.base.name}'),
    child: PainelCustomizado(
      estilo: montado.base,
      montagem: montado,
      historicoVelocidade: List.of(_historico),
      leitura: leituraDoPainel(widget.telemetry),
    ),
  );

  Widget _painelCustomizado(EstiloPainel estilo) => _AjusteTela(
    key: ValueKey('estilo-${estilo.name}'),
    child: PainelCustomizado(
      estilo: estilo,
      historicoVelocidade: List.of(_historico),
      leitura: leituraDoPainel(widget.telemetry),
    ),
  );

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
    final perfil = widget.escolha.automatico
        ? PerfilPainelVeiculo.paraModelo(widget.marca)
        : null;
    final indiceMontado = widget.escolha.montado;
    final montado =
        indiceMontado != null && indiceMontado < widget.paineisMontados.length
        ? widget.paineisMontados[indiceMontado]
        : null;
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

    final topo = _TopoDirecao(
      statusText: widget.statusText,
      statusColor: widget.statusColor,
      onSair: widget.onSair,
      rotuloEstilo: widget.escolha.automatico
          ? 'Automático'
          : montado?.nome ?? widget.escolha.estilo?.rotulo ?? 'Padrão',
      onEstilo: _escolherEstilo,
    );
    final area = perfil != null
        ? _painelVeiculo(perfil)
        : montado != null
        ? _painelMontado(montado, indiceMontado!)
        : widget.escolha.estilo != null
        ? _painelCustomizado(widget.escolha.estilo!)
        : LayoutBuilder(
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
                    rodape,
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
                  rodape,
                ],
              );
            },
          );

    final estiloManual = widget.escolha.estilo;
    final fundo = perfil != null
        ? PainelVeiculo.corDeFundo(perfil)
        : montado != null
        ? PainelCustomizado.corDeFundo(montado.base)
        : estiloManual != null
        ? PainelCustomizado.corDeFundo(estiloManual)
        : const Color(0xFF000000);

    // Esc sai do Modo Painel; nada aqui é selecionável.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onSair,
      },
      child: Focus(
        autofocus: true,
        child: SelectionContainer.disabled(
          child: Scaffold(
            backgroundColor: fundo,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, tela) {
                  if (tela.maxWidth > tela.maxHeight) {
                    return _TelaCheia(topo: topo, picos: picos, child: area);
                  }
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                      children: [
                        topo,
                        Expanded(child: area),
                        const SizedBox(height: 8),
                        picos,
                      ],
                    ),
                  );
                },
              ),
            ),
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
  final String rotuloEstilo;
  final VoidCallback onEstilo;

  const _TopoDirecao({
    required this.statusText,
    required this.statusColor,
    required this.onSair,
    required this.rotuloEstilo,
    required this.onEstilo,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, caixa) => Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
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
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: caixa.maxWidth * .45),
            child: TextButton.icon(
              onPressed: onEstilo,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFBFC4CC),
              ),
              icon: const Icon(Icons.palette_outlined, size: 20),
              label: Text(
                rotuloEstilo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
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
      ),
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
          Flexible(
            child: Text(
              rotulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF7D828C),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          /*
          Números grandes, como o hodômetro no celular em pé, diminuem a
          fonte para caber no espaço em vez de passar da borda.
          */
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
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
          Expanded(
            child: Text(
              rotulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF6C7078),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 6),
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

/// Galeria com prévia ao vivo de cada painel, para escolher antes de aplicar.
class _GaleriaEstilos extends StatelessWidget {
  final EscolhaPainel atual;
  final PerfilPainelVeiculo? perfil;
  final String? versao, ano;
  final List<PainelMontado> paineisMontados;
  final bool modoEntusiasta;

  const _GaleriaEstilos({
    required this.atual,
    required this.perfil,
    this.versao,
    this.ano,
    this.paineisMontados = const [],
    this.modoEntusiasta = true,
  });

  /// Mesmos valores de exemplo da prévia dos painéis.
  static const _exemplo = LeituraPainel(
    velocidade: 96,
    rpm: 4576,
    temperatura: 90,
    bateria: 13.7,
    hodometro: 14281,
    marcha: '5',
    combustivelPercentual: 68,
    parcialKm: 0.9,
    consumoMedioKmL: 11.8,
    autonomiaKm: 384,
    pressaoOleoBar: 4.5,
    pressaoTurboBar: 0.7,
    indicadores: {
      IndicadorPainel.setaEsquerda: false,
      IndicadorPainel.luzesPosicao: true,
      IndicadorPainel.farolBaixo: true,
      IndicadorPainel.farolAlto: false,
      IndicadorPainel.sistemaCarga: false,
      IndicadorPainel.pressaoOleo: false,
      IndicadorPainel.sistemaFreio: false,
      IndicadorPainel.airbag: false,
      IndicadorPainel.injecao: false,
      IndicadorPainel.setaDireita: false,
    },
  );

  Widget _previa(Widget painel) => FittedBox(
    fit: BoxFit.contain,
    child: SizedBox(width: 720, child: painel),
  );

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height * 0.85;
    final perfil = this.perfil;
    final opcoes = <(Object, String, String, Widget, int?, Object?)>[
      (
        const EscolhaPainel.automatico(),
        'Automático',
        perfil == null
            ? 'Painel padrão: o veículo não tem painel próprio'
            : 'Painel do ${perfil.nome}',
        perfil == null
            ? const _PreviaPadrao()
            : _previa(
                PainelVeiculo(
                  perfil: perfil,
                  leitura: _exemplo,
                  versao: versao,
                  ano: ano,
                ),
              ),
        null,
        null,
      ),
      if (modoEntusiasta)
        for (var i = 0; i < paineisMontados.length; i++)
          (
            EscolhaPainel.montado(i),
            paineisMontados[i].nome,
            'Meu painel, base ${paineisMontados[i].base.rotulo}',
            _previa(
              PainelCustomizado(
                estilo: paineisMontados[i].base,
                montagem: paineisMontados[i],
                leitura: _exemplo,
              ),
            ),
            null,
            _EditarPainel(i),
          ),
      if (modoEntusiasta && paineisMontados.length < 3)
        (
          const _EditarPainel(null),
          'Criar painel',
          'Monte o seu com peças de outros painéis',
          const _PreviaCriar(),
          null,
          null,
        ),
      (
        const EscolhaPainel.padrao(),
        'Padrão',
        'Painel original do CARNalyzer',
        const _PreviaPadrao(),
        null,
        null,
      ),
      if (modoEntusiasta)
        for (final estilo in EstiloPainel.values)
          (
            EscolhaPainel.estilo(estilo),
            estilo.rotulo,
            estilo.referencia != null
                ? 'Inspirado em ${estilo.referencia}'
                : 'Estilo genérico',
            _previa(PainelCustomizado(estilo: estilo, leitura: _exemplo)),
            estilo.destaque,
            null,
          ),
    ];
    return SizedBox(
      height: altura,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Icon(Icons.palette_outlined, color: Color(0xFFBFC4CC)),
                  SizedBox(width: 10),
                  Text(
                    'Estilo do painel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'No automático, o painel segue o veículo escolhido na tela Veículo. Os estilos são próprios do CARNalyzer, alguns inspirados em painéis de carros conhecidos. Segure um painel seu para editar.',
                style: TextStyle(color: Color(0xFF7D828C), fontSize: 13),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final colunas = c.maxWidth >= 900
                      ? 3
                      : c.maxWidth >= 560
                      ? 2
                      : 1;
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: colunas,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.45,
                    ),
                    itemCount: opcoes.length,
                    itemBuilder: (context, i) {
                      final (
                        toque,
                        titulo,
                        subtitulo,
                        previa,
                        destaque,
                        segurar,
                      ) = opcoes[i];
                      return _CartaoEstilo(
                        titulo: titulo,
                        subtitulo: subtitulo,
                        previa: previa,
                        destaque: destaque,
                        selecionado: toque == atual,
                        onTap: () => Navigator.of(context).pop(toque),
                        onLongPress: segurar == null
                            ? null
                            : () => Navigator.of(context).pop(segurar),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartaoEstilo extends StatelessWidget {
  final String titulo, subtitulo;
  final Widget previa;
  final int? destaque;
  final bool selecionado;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _CartaoEstilo({
    required this.titulo,
    required this.subtitulo,
    required this.previa,
    required this.destaque,
    required this.selecionado,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final destaque = this.destaque;
    final corBorda = selecionado
        ? (destaque != null ? Color(destaque) : const Color(0xFF28E06A))
        : const Color(0xFF1C1F27);
    return Material(
      color: const Color(0xFF050608),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: corBorda, width: selecionado ? 2 : 1),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: IgnorePointer(child: SizedBox.expand(child: previa)),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          subtitulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7D828C),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selecionado)
                    Icon(Icons.check_circle, color: corBorda, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviaCriar extends StatelessWidget {
  const _PreviaCriar();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF000000),
      child: Center(
        child: Icon(
          Icons.dashboard_customize_outlined,
          color: Color(0xFF28E06A),
          size: 40,
        ),
      ),
    );
  }
}

class _PreviaPadrao extends StatelessWidget {
  const _PreviaPadrao();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF000000),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.speed, color: Color(0xFF28E06A), size: 34),
            SizedBox(width: 8),
            Icon(Icons.speed, color: Color(0xFFFF8A1E), size: 26),
            SizedBox(width: 8),
            Icon(Icons.thermostat, color: Color(0xFF2BA8FF), size: 26),
          ],
        ),
      ),
    );
  }
}

/*
Em paisagem o painel ocupa a tela toda. A barra de cima e os picos
aparecem ao deslizar a partir da borda de cima ou de baixo, como as barras
do Android, e somem sozinhos depois de alguns segundos.
*/
class _TelaCheia extends StatefulWidget {
  final Widget topo, picos, child;

  const _TelaCheia({
    required this.topo,
    required this.picos,
    required this.child,
  });

  @override
  State<_TelaCheia> createState() => _TelaCheiaState();
}

class _TelaCheiaState extends State<_TelaCheia> {
  static bool _dicaJaMostrada = false;
  bool _controles = false;
  bool _dica = false;
  Timer? _timer;
  double? _inicioArrasto;

  @override
  void initState() {
    super.initState();
    if (!_dicaJaMostrada) {
      _dicaJaMostrada = true;
      _dica = true;
      _timer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _dica = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _mostrarControles() {
    _timer?.cancel();
    setState(() {
      _controles = true;
      _dica = false;
    });
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controles = false);
    });
  }

  Widget _barra({required bool cima, required Widget child}) => IgnorePointer(
    ignoring: !_controles,
    child: Listener(
      onPointerDown: (_) => _mostrarControles(),
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        offset: _controles ? Offset.zero : Offset(0, cima ? -1.2 : 1.2),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: cima ? Alignment.topCenter : Alignment.bottomCenter,
              end: cima ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Color(0xF2000000), Color(0x00000000)],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, cima ? 8 : 24, 16, cima ? 24 : 10),
            child: child,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, caixa) {
        const borda = 56.0;
        return Listener(
          onPointerSignal: (evento) {
            if (evento is PointerScrollEvent) _mostrarControles();
          },
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragStart: (d) => _inicioArrasto = d.localPosition.dy,
            onVerticalDragEnd: (d) {
              final inicio = _inicioArrasto;
              final velocidade = d.primaryVelocity ?? 0;
              if (inicio == null) return;
              final doTopo = inicio < borda && velocidade > 0;
              final deBaixo =
                  inicio > caixa.maxHeight - borda && velocidade < 0;
              if (doTopo || deBaixo) _mostrarControles();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.child,
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _barra(cima: true, child: widget.topo),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _barra(cima: false, child: widget.picos),
                ),
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _dica ? 1 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xCC111318),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.swipe_down,
                                  size: 16,
                                  color: Color(0xFFBFC4CC),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Deslize da borda para ver os controles',
                                  style: TextStyle(
                                    color: Color(0xFFBFC4CC),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

/*
Monta o painel na largura que melhor preenche o espaço e amplia ou reduz
por igual, sem deformar, para caber inteiro. Em empate, fica com a largura
menor, que deixa a letra maior.
*/
class _AjusteTela extends SingleChildRenderObjectWidget {
  const _AjusteTela({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderAjusteTela();
}

class _RenderAjusteTela extends RenderProxyBox {
  Size? _espaco;
  double _largura = 0;
  double _escala = 1;
  Offset _deslocamento = Offset.zero;

  double _alturaCom(double largura) {
    child!.layout(
      BoxConstraints.tightFor(width: largura),
      parentUsesSize: true,
    );
    return child!.size.height;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    if (child == null || size.isEmpty) return;
    final w = size.width, h = size.height;
    if (_espaco != size) {
      _espaco = size;
      var melhorArea = -1.0;
      /*
      Em retrato o painel nunca fica mais estreito que a tela: montar
      estreito e ampliar deixaria os mostradores menores.
      */
      final fatores = h > w
          ? const [1.0, 1.15, 1.3]
          : const [.55, .65, .75, .85, 1.0, 1.15, 1.3, 1.5, 1.75];
      for (final fator in fatores) {
        final largura = w * fator;
        final altura = _alturaCom(largura);
        final escala = math.min(w / largura, h / altura);
        final area = largura * altura * escala * escala;
        if (area > melhorArea * 1.02) {
          melhorArea = area;
          _largura = largura;
        }
      }
    }
    final altura = _alturaCom(_largura);
    _escala = math.min(w / _largura, h / altura);
    _deslocamento = Offset(
      (w - _largura * _escala) / 2,
      (h - altura * _escala) / 2,
    );
  }

  Matrix4 get _transformacao =>
      Matrix4.translationValues(_deslocamento.dx, _deslocamento.dy, 0)
        ..multiply(Matrix4.diagonal3Values(_escala, _escala, 1));

  @override
  void paint(PaintingContext context, Offset offset) {
    final filho = child;
    if (filho == null) return;
    context.pushTransform(
      needsCompositing,
      offset,
      _transformacao,
      (contexto, deslocamento) => contexto.paintChild(filho, deslocamento),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final filho = child;
    if (filho == null) return false;
    return result.addWithPaintTransform(
      transform: _transformacao,
      position: position,
      hitTest: (resultado, ponto) => filho.hitTest(resultado, position: ponto),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transformacao);
}

/*
Painel de instrumentos da Telemetria Simples. Mostra o mesmo painel escolhido
no Modo Painel (o do veículo no Automático, um estilo ou um painel próprio),
num quadro do tamanho da tela. Quando a escolha é o Padrão, a Telemetria
continua com os cartões.
*/
class PainelTelemetriaSimples extends StatefulWidget {
  const PainelTelemetriaSimples({
    super.key,
    required this.telemetry,
    required this.escolha,
    this.marca,
    this.versao,
    this.ano,
    this.paineisMontados = const [],
  });

  final Esp32Telemetry? telemetry;
  final EscolhaPainel escolha;
  final String? marca, versao, ano;
  final List<PainelMontado> paineisMontados;

  /// Indica se a escolha tem um painel desenhado, e não o Padrão.
  static bool temPainel(
    EscolhaPainel escolha,
    String? marca,
    List<PainelMontado> montados,
  ) {
    if (escolha.automatico)
      return PerfilPainelVeiculo.paraModelo(marca) != null;
    final indice = escolha.montado;
    if (indice != null) return indice < montados.length;
    return escolha.estilo != null;
  }

  @override
  State<PainelTelemetriaSimples> createState() =>
      _PainelTelemetriaSimplesState();
}

class _PainelTelemetriaSimplesState extends State<PainelTelemetriaSimples> {
  final List<double?> _historico = [];

  @override
  void didUpdateWidget(PainelTelemetriaSimples antigo) {
    super.didUpdateWidget(antigo);
    final d = widget.telemetry;
    if (d == null || identical(d, antigo.telemetry)) return;
    _historico.add(d.hasSignal('speedKmh') ? d.speedKmh : null);
    if (_historico.length > _ModoDirecaoState._tamanhoHistorico) {
      _historico.removeAt(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final leitura = leituraDoPainel(widget.telemetry);
    final escolha = widget.escolha;
    final perfil = escolha.automatico
        ? PerfilPainelVeiculo.paraModelo(widget.marca)
        : null;
    final indice = escolha.montado;
    final montado = indice != null && indice < widget.paineisMontados.length
        ? widget.paineisMontados[indice]
        : null;
    final Widget painel;
    final Color fundo;
    final String chave;
    if (perfil != null) {
      painel = PainelVeiculo(
        perfil: perfil,
        leitura: leitura,
        versao: widget.versao,
        ano: widget.ano,
      );
      fundo = PainelVeiculo.corDeFundo(perfil);
      chave = 'veiculo-${perfil.name}';
    } else if (montado != null) {
      painel = PainelCustomizado(
        estilo: montado.base,
        montagem: montado,
        historicoVelocidade: List.of(_historico),
        leitura: leitura,
      );
      fundo = PainelCustomizado.corDeFundo(montado.base);
      chave = 'montado-$indice-${montado.base.name}';
    } else if (escolha.estilo != null) {
      painel = PainelCustomizado(
        estilo: escolha.estilo!,
        historicoVelocidade: List.of(_historico),
        leitura: leitura,
      );
      fundo = PainelCustomizado.corDeFundo(escolha.estilo!);
      chave = 'estilo-${escolha.estilo!.name}';
    } else {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, caixa) {
        // Quadro deitado, como o painel de um carro, sem passar da tela.
        final altura = (caixa.maxWidth * .62).clamp(220.0, 460.0);
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: ColoredBox(
            color: fundo,
            child: SizedBox(
              width: double.infinity,
              height: altura,
              child: SelectionContainer.disabled(
                child: _AjusteTela(key: ValueKey(chave), child: painel),
              ),
            ),
          ),
        );
      },
    );
  }
}
