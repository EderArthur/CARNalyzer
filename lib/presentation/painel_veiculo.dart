import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'painel_customizado.dart'
    show LeituraPainel, IndicadorPainel, TemaPainel;

/// O catálogo atual guarda o nome do veículo no campo `brand` e a versão
/// no campo `model`. Passe `brand` a [paraModelo].
enum PerfilPainelVeiculo {
  fastback('Fiat Fastback', 'Impetus 7″'),
  pulse('Fiat Pulse', 'Impetus 7″'),
  toro('Fiat Toro', 'Volcano, instrumentos e LEDs'),
  compass('Jeep Compass', 'Limited 10,25″');

  const PerfilPainelVeiculo(this.nome, this.referencia);
  final String nome;
  final String referencia;

  static PerfilPainelVeiculo? paraModelo(String? modelo) =>
      switch (modelo?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')) {
        'fastback' || 'fiat fastback' => fastback,
        'pulse' || 'fiat pulse' => pulse,
        'toro' || 'fiat toro' => toro,
        'compass' || 'jeep compass' => compass,
        _ => null,
      };
}

class PainelVeiculo extends StatelessWidget {
  const PainelVeiculo({
    super.key,
    required this.perfil,
    required this.leitura,
    this.versao,
    this.ano,
    this.velocidadeMaxima = 200,
    this.rpmMaximo = 8000,
  }) : assert(velocidadeMaxima > 0),
       assert(rpmMaximo > 0);

  final PerfilPainelVeiculo perfil;
  final LeituraPainel leitura;
  final String? versao, ano;
  final double velocidadeMaxima, rpmMaximo;

  /// Cor de fundo do painel, para a tela em volta combinar com ele.
  static Color corDeFundo(PerfilPainelVeiculo perfil) =>
      _Cores.para(perfil).fundo;

  /// Cores do painel, para os cartões da Telemetria Simples.
  static TemaPainel tema(PerfilPainelVeiculo perfil) {
    final c = _Cores.para(perfil);
    return TemaPainel(
      fundo: c.fundo,
      superficie: c.superficie,
      borda: c.borda,
      texto: c.texto,
      suave: c.suave,
      destaque: c.acento,
    );
  }

  @override
  Widget build(BuildContext context) {
    final estilo = _Cores.para(perfil);
    final leitura = this.leitura;
    final velocidade = _Sinal(
      'VELOCIDADE',
      'km/h',
      leitura.velocidade,
      0,
      velocidadeMaxima,
    );
    final giro = _Sinal('GIRO', 'rpm', leitura.rpm, 0, rpmMaximo);
    final agua = _Sinal('ÁGUA', '°C', leitura.temperatura, 40, 120);
    final nivel = leitura.combustivelPercentual;
    final energia = _Sinal(
      _valido(nivel) ? 'COMBUSTÍVEL' : 'CARGA',
      '%',
      _valido(nivel) ? nivel : leitura.cargaPercentual,
      0,
      100,
    );
    final titulo = [
      perfil.nome,
      if (versao?.trim().isNotEmpty == true) versao!.trim(),
      if (ano?.trim().isNotEmpty == true) ano!.trim(),
    ].join(' ');
    final marcha = leitura.marcha?.trim();
    final indicadores = [
      for (final luz in IndicadorPainel.values)
        if (leitura.indicadores[luz] == true) _Pilula(luz.rotulo, estilo.aviso),
    ];

    Widget relogio(_Sinal sinal, _Forma forma, {bool principal = false}) =>
        _Instrumento(
          sinal: sinal,
          forma: forma,
          cores: estilo,
          principal: principal,
        );
    Widget medidor(_Sinal sinal) => _MedidorAuxiliar(sinal, estilo);
    List<Widget> auxiliares() => [
      if (_valido(agua.valor)) medidor(agua),
      if (_valido(energia.valor)) medidor(energia),
    ];

    final instrumentos = switch (perfil) {
      PerfilPainelVeiculo.fastback => Column(
        children: [
          _Faixas(
            esquerda: relogio(giro, _Forma.lamina),
            centro: relogio(velocidade, _Forma.numeral, principal: true),
            direita: _Grupo(children: auxiliares()),
            centroFlex: 5,
          ),
          const SizedBox(height: 10),
          _Regua(giro, estilo, segmentos: 22, inclinada: true),
        ],
      ),
      PerfilPainelVeiculo.pulse => _Faixas(
        esquerda: _Grupo(children: [if (_valido(agua.valor)) medidor(agua)]),
        centro: relogio(velocidade, _Forma.anel, principal: true),
        direita: _Grupo(
          children: [
            if (_valido(energia.valor)) medidor(energia),
            medidor(giro),
          ],
        ),
        centroFlex: 6,
      ),
      PerfilPainelVeiculo.toro => Column(
        children: [
          _Faixas(
            esquerda: relogio(giro, _Forma.ponteiro),
            centro: _Computador(
              cores: estilo,
              marcha: marcha,
              leitura: leitura,
            ),
            direita: relogio(velocidade, _Forma.ponteiro, principal: true),
            lateralFlex: 4,
            centroFlex: 3,
          ),
          if (auxiliares().isNotEmpty) _FaixaAuxiliar(children: auxiliares()),
        ],
      ),
      PerfilPainelVeiculo.compass => Column(
        children: [
          _Faixas(
            esquerda: relogio(velocidade, _Forma.arco, principal: true),
            centro: _Computador(
              cores: estilo,
              marcha: marcha,
              leitura: leitura,
            ),
            direita: relogio(giro, _Forma.arco),
            lateralFlex: 4,
            centroFlex: 3,
          ),
          if (auxiliares().isNotEmpty) _FaixaAuxiliar(children: auxiliares()),
        ],
      ),
    };

    return Semantics(
      container: true,
      label: titulo,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            perfil == PerfilPainelVeiculo.toro ? 27 : 16,
          ),
          border: Border.all(color: estilo.borda),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [estilo.superficie, estilo.fundo],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                titulo,
                style: TextStyle(
                  color: estilo.texto,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (indicadores.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 7, runSpacing: 4, children: indicadores),
              ],
              const SizedBox(height: 10),
              instrumentos,
              const SizedBox(height: 12),
              if (perfil == PerfilPainelVeiculo.fastback ||
                  perfil == PerfilPainelVeiculo.pulse)
                Wrap(
                  spacing: 20,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (marcha?.isNotEmpty == true)
                      _Ficha('MARCHA', marcha!, estilo),
                    if (_valido(leitura.autonomiaKm))
                      _Ficha(
                        'AUTONOMIA',
                        _texto(leitura.autonomiaKm, unidade: 'km'),
                        estilo,
                      ),
                  ],
                ),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (_valido(leitura.hodometro))
                    _Ficha(
                      'HODÔMETRO',
                      _texto(leitura.hodometro, unidade: 'km'),
                      estilo,
                    ),
                  if (_valido(leitura.bateria))
                    _Ficha(
                      'BATERIA',
                      _texto(leitura.bateria, casas: 1, unidade: 'V'),
                      estilo,
                    ),
                  if (_valido(leitura.parcialKm))
                    _Ficha(
                      'PARCIAL',
                      _texto(leitura.parcialKm, casas: 1, unidade: 'km'),
                      estilo,
                    ),
                ],
              ),
              if (leitura.mensagemPainel?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(
                  leitura.mensagemPainel!,
                  style: TextStyle(color: estilo.aviso),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _Forma { numeral, lamina, anel, ponteiro, arco }

bool _valido(double? numero) => numero?.isFinite ?? false;

String _texto(double? numero, {int casas = 0, String unidade = ''}) {
  if (!_valido(numero)) return '—';
  final valor = numero!.toStringAsFixed(casas).replaceAll('.', ',');
  return unidade.isEmpty ? valor : '$valor $unidade';
}

class _Sinal {
  const _Sinal(this.nome, this.unidade, this.valor, this.minimo, this.maximo);
  final String nome, unidade;
  final double? valor;
  final double minimo, maximo;

  double get proporcao => !_valido(valor)
      ? 0
      : ((valor! - minimo) / (maximo - minimo)).clamp(0.0, 1.0);
}

class _Cores {
  const _Cores(
    this.fundo,
    this.superficie,
    this.borda,
    this.texto,
    this.suave,
    this.acento,
    this.aviso,
  );
  final Color fundo, superficie, borda, texto, suave, acento, aviso;

  static _Cores para(PerfilPainelVeiculo perfil) => switch (perfil) {
    PerfilPainelVeiculo.fastback => const _Cores(
      Color(0xff0a101a),
      Color(0xff182837),
      Color(0xff3b4d5e),
      Color(0xfff5f7fc),
      Color(0xffa9bbc9),
      Color(0xfff6ac60),
      Color(0xffff9785),
    ),
    PerfilPainelVeiculo.pulse => const _Cores(
      Color(0xff101019),
      Color(0xff211c33),
      Color(0xff4d4267),
      Color(0xfff8f3ff),
      Color(0xffc8b9d7),
      Color(0xffff746f),
      Color(0xffffc47d),
    ),
    PerfilPainelVeiculo.toro => const _Cores(
      Color(0xff141615),
      Color(0xff242a28),
      Color(0xff555f56),
      Color(0xfff6f6ea),
      Color(0xffb7c5b6),
      Color(0xffdeda9e),
      Color(0xffffa47d),
    ),
    PerfilPainelVeiculo.compass => const _Cores(
      Color(0xff09131b),
      Color(0xff13252c),
      Color(0xff3b6068),
      Color(0xffebf6f5),
      Color(0xffaac8c9),
      Color(0xff7be1cf),
      Color(0xffffb185),
    ),
  };
}

class _Faixas extends StatelessWidget {
  const _Faixas({
    required this.esquerda,
    required this.centro,
    required this.direita,
    this.lateralFlex = 3,
    required this.centroFlex,
  });
  final Widget esquerda, centro, direita;
  final int lateralFlex, centroFlex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) {
      final altura = (caixa.maxWidth * .29).clamp(108.0, 275.0);
      return SizedBox(
        height: altura,
        child: Row(
          children: [
            Expanded(flex: lateralFlex, child: esquerda),
            const SizedBox(width: 5),
            Expanded(flex: centroFlex, child: centro),
            const SizedBox(width: 5),
            Expanded(flex: lateralFlex, child: direita),
          ],
        ),
      );
    },
  );
}

class _FaixaAuxiliar extends StatelessWidget {
  const _FaixaAuxiliar({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        for (final child in children)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: child,
            ),
          ),
      ],
    ),
  );
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final child in children)
        Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: child),
    ],
  );
}

class _Instrumento extends StatelessWidget {
  const _Instrumento({
    required this.sinal,
    required this.forma,
    required this.cores,
    this.principal = false,
  });
  final _Sinal sinal;
  final _Forma forma;
  final _Cores cores;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final digital = forma == _Forma.numeral;
    final posicao = switch (forma) {
      _Forma.ponteiro => const Alignment(0, .66),
      _Forma.arco => const Alignment(0, .47),
      _ => Alignment.center,
    };
    return Semantics(
      label: '${sinal.nome} ${_texto(sinal.valor, unidade: sinal.unidade)}',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _Mostrador(sinal, forma, cores),
          child: Align(
            alignment: posicao,
            child: FractionallySizedBox(
              widthFactor: digital ? .86 : .66,
              heightFactor: digital ? .94 : .34,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (digital)
                      Text(
                        sinal.nome,
                        style: TextStyle(
                          color: cores.suave,
                          fontSize: 13,
                          letterSpacing: 2,
                        ),
                      ),
                    Text(
                      _texto(sinal.valor),
                      style: TextStyle(
                        color: cores.texto,
                        fontSize: principal ? 76 : 51,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sinal.unidade,
                      style: TextStyle(
                        color: cores.suave,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Mostrador extends CustomPainter {
  const _Mostrador(this.sinal, this.forma, this.cores);
  final _Sinal sinal;
  final _Forma forma;
  final _Cores cores;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..isAntiAlias = true;
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide * .45;
    if (raio < 3) return;
    if (forma == _Forma.numeral || forma == _Forma.lamina) {
      final area = (Offset.zero & size).deflate(3);
      final recuo = math.min(area.width * .24, 31.0);
      final faceta = Path()
        ..moveTo(area.left + recuo, area.top)
        ..lineTo(area.right - recuo, area.top)
        ..lineTo(area.right, area.top + recuo)
        ..lineTo(area.right - 2, area.bottom - recuo)
        ..lineTo(area.right - recuo, area.bottom)
        ..lineTo(area.left + recuo, area.bottom)
        ..lineTo(area.left, area.bottom - recuo)
        ..close();
      canvas.drawPath(faceta, tinta..color = cores.fundo);
      canvas.drawPath(
        faceta,
        tinta
          ..style = PaintingStyle.stroke
          ..color = cores.borda
          ..strokeWidth = 1.2,
      );
      final base = area.bottom - 6;
      final cheio =
          area.left + recuo + (area.width - recuo * 2) * sinal.proporcao;
      canvas.drawLine(
        Offset(area.left + recuo, base),
        Offset(cheio, base),
        tinta
          ..color = cores.acento
          ..strokeWidth = 3,
      );
      return;
    }
    final ponteiro = forma == _Forma.ponteiro;
    final arco = forma == _Forma.arco;
    final inicio = math.pi * (arco ? .98 : .76);
    final giro = math.pi * (arco ? 1.04 : 1.48);
    final rect = Rect.fromCenter(
      center: centro,
      width: raio * (arco ? 2.06 : 2),
      height: raio * (arco ? 1.62 : 2),
    );
    if (ponteiro || forma == _Forma.anel) {
      canvas.drawCircle(centro, raio * 1.065, tinta..color = cores.fundo);
      canvas.drawCircle(
        centro,
        raio * 1.045,
        tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = cores.borda,
      );
    }
    void linha(double de, double ate, Color cor, double grossura) {
      canvas.drawArc(
        rect,
        inicio + giro * de,
        giro * (ate - de),
        false,
        tinta
          ..style = PaintingStyle.stroke
          ..color = cor
          ..strokeWidth = grossura
          ..strokeCap = StrokeCap.round,
      );
    }

    linha(0, 1, cores.borda, arco ? 6 : 3);
    if (!ponteiro && sinal.proporcao > 0)
      linha(0, sinal.proporcao, cores.acento, arco ? 5 : 4);
    if (ponteiro && sinal.unidade == 'rpm') linha(.81, 1, cores.aviso, 3);
    for (var i = 0; i <= 24; i++) {
      final a = inicio + giro * i / 24;
      final vetor = Offset(
        math.cos(a) * rect.width / 2,
        math.sin(a) * rect.height / 2,
      );
      final principal = i % 6 == 0;
      canvas.drawLine(
        centro + vetor * .9,
        centro + vetor * (principal ? .76 : .84),
        tinta
          ..color = principal ? cores.suave : cores.borda
          ..strokeWidth = principal ? 1.7 : 1,
      );
      if (principal && raio >= 29 && (ponteiro || arco)) {
        final divisor = sinal.unidade == 'rpm' ? 1000 : 1;
        final valor =
            ((sinal.minimo + (sinal.maximo - sinal.minimo) * i / 24) / divisor)
                .round();
        final texto = TextPainter(
          text: TextSpan(
            text: '$valor',
            style: TextStyle(
              color: cores.suave,
              fontSize: (raio * .13).clamp(7.0, 17.0),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        texto.paint(
          canvas,
          centro + vetor * .63 - Offset(texto.width / 2, texto.height / 2),
        );
        texto.dispose();
      }
    }
    if (ponteiro && _valido(sinal.valor)) {
      final angulo = inicio + giro * sinal.proporcao;
      final v = Offset(math.cos(angulo), math.sin(angulo)) * raio;
      canvas.drawLine(
        centro - v * .11,
        centro + v * .72,
        tinta
          ..color = cores.aviso
          ..strokeWidth = math.max(2, raio * .039),
      );
      canvas.drawCircle(centro, raio * .065, tinta..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(covariant _Mostrador old) =>
      sinal.valor != old.sinal.valor ||
      sinal.minimo != old.sinal.minimo ||
      sinal.maximo != old.sinal.maximo ||
      sinal.unidade != old.sinal.unidade ||
      forma != old.forma ||
      cores.acento != old.cores.acento;
}

class _Regua extends StatelessWidget {
  const _Regua(
    this.sinal,
    this.cores, {
    this.segmentos = 10,
    this.inclinada = false,
  });
  final _Sinal sinal;
  final _Cores cores;
  final int segmentos;
  final bool inclinada;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${sinal.nome} ${_texto(sinal.valor, unidade: sinal.unidade)}',
    child: SizedBox(
      height: inclinada ? 13 : 6,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < segmentos; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: (i + .5) / segmentos <= sinal.proporcao
                        ? cores.acento
                        : cores.borda,
                    borderRadius: BorderRadius.circular(inclinada ? 0 : 2),
                  ),
                  child: SizedBox(
                    height: inclinada ? 6 + 7 * i / (segmentos - 1) : 6,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _MedidorAuxiliar extends StatelessWidget {
  const _MedidorAuxiliar(this.sinal, this.cores);
  final _Sinal sinal;
  final _Cores cores;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          '${sinal.nome}  ${_texto(sinal.valor, unidade: sinal.unidade)}',
          style: TextStyle(
            color: cores.suave,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 4),
      _Regua(sinal, cores),
    ],
  );
}

class _Ficha extends StatelessWidget {
  const _Ficha(this.rotulo, this.valor, this.cores);
  final String rotulo, valor;
  final _Cores cores;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        rotulo,
        style: TextStyle(color: cores.suave, fontSize: 10, letterSpacing: 1),
      ),
      Text(
        valor,
        style: TextStyle(
          color: cores.texto,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _Computador extends StatelessWidget {
  const _Computador({
    required this.cores,
    required this.marcha,
    required this.leitura,
  });
  final _Cores cores;
  final String? marcha;
  final LeituraPainel leitura;

  @override
  Widget build(BuildContext context) => Container(
    height: double.infinity,
    decoration: BoxDecoration(
      color: cores.fundo,
      border: Border.all(color: cores.borda),
      borderRadius: BorderRadius.circular(7),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (marcha?.isNotEmpty == true) _Ficha('MARCHA', marcha!, cores),
          if (_valido(leitura.autonomiaKm))
            _Ficha(
              'AUTONOMIA',
              _texto(leitura.autonomiaKm, unidade: 'km'),
              cores,
            ),
          if (_valido(leitura.consumoMedioKmL))
            _Ficha(
              'CONSUMO',
              _texto(leitura.consumoMedioKmL, casas: 1, unidade: 'km/L'),
              cores,
            ),
          if (marcha?.isNotEmpty != true &&
              !_valido(leitura.autonomiaKm) &&
              !_valido(leitura.consumoMedioKmL))
            _Ficha('COMPUTADOR', '—', cores),
        ],
      ),
    ),
  );
}

class _Pilula extends StatelessWidget {
  const _Pilula(this.texto, this.cor);
  final String texto;
  final Color cor;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: cor.withAlpha(110)),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Text(texto, style: TextStyle(color: cor, fontSize: 11)),
    ),
  );
}
