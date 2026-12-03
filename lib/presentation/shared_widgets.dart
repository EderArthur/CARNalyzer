part of '../main.dart';

/// Tipos de aviso exibidos na parte inferior da tela.
enum TipoAviso { info, sucesso, erro }

void mostrarAviso(
  BuildContext context,
  String mensagem, {
  TipoAviso tipo = TipoAviso.info,
}) {
  final (icon, color) = switch (tipo) {
    TipoAviso.info => (Icons.info_outline, CoresAplicacao.mint),
    TipoAviso.sucesso => (Icons.check_circle_outline, CoresAplicacao.green),
    TipoAviso.erro => (Icons.error_outline, CoresAplicacao.red),
  };
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(mensagem)),
          ],
        ),
      ),
    );
}

/// Área rolável centralizada com largura máxima, usada por todas as telas.
class ConteudoPagina extends StatefulWidget {
  final Widget child;
  final double maxWidth;

  /*
  Deixa a barra de rolagem sempre visível, para textos longos em que não
  daria para perceber que tem mais conteúdo embaixo.
  */
  final bool barraSempreVisivel;

  const ConteudoPagina({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.barraSempreVisivel = false,
  });

  @override
  State<ConteudoPagina> createState() => _ConteudoPaginaState();
}

class _ConteudoPaginaState extends State<ConteudoPagina> {
  final _rolagem = ScrollController();

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final horizontal = compact ? 14.0 : 20.0;
        return ValueListenableBuilder<bool>(
          valueListenable: ZonaGestosProprios.pincaAtiva,
          builder: (context, pinca, _) {
            final pagina = SingleChildScrollView(
              controller: _rolagem,
              /*
              Com dois dedos no gráfico, a página para de rolar e a pinça
              fica com o gráfico.
              */
              physics: pinca ? const NeverScrollableScrollPhysics() : null,
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.maxWidth),
                  child: widget.child,
                ),
              ),
            );
            if (!widget.barraSempreVisivel) return pagina;
            return Scrollbar(
              controller: _rolagem,
              thumbVisibility: true,
              child: pagina,
            );
          },
        );
      },
    );
  }
}

/*
Área com gestos próprios, como o gráfico. O arrasto lateral entre abas
ignora toques que começam aqui e, com dois dedos dentro dela, a rolagem da
página trava para a pinça funcionar.
*/
class ZonaGestosProprios extends StatelessWidget {
  final Widget child;

  const ZonaGestosProprios({super.key, required this.child});

  static final Set<int> _ponteiros = {};
  static final ValueNotifier<bool> pincaAtiva = ValueNotifier(false);

  static bool contem(int ponteiro) => _ponteiros.contains(ponteiro);

  static void _soltar(PointerEvent e) {
    _ponteiros.remove(e.pointer);
    pincaAtiva.value = _ponteiros.length >= 2;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      _ponteiros.add(e.pointer);
      pincaAtiva.value = _ponteiros.length >= 2;
    },
    onPointerUp: _soltar,
    onPointerCancel: _soltar,
    child: child,
  );
}

/// Cartão de seção com título opcional.
class CartaoSecao extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const CartaoSecao({
    super.key,
    this.title,
    this.icon,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: palette.destaque),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: TextStyle(
                      color: palette.texto,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

/// Ponto de status; `lit` alterna com animação curta (sem loop infinito).
class PontoStatus extends StatelessWidget {
  final Color color;
  final bool lit;
  final bool glow;
  final double size;

  const PontoStatus({
    super.key,
    required this.color,
    this.lit = true,
    this.glow = false,
    this.size = 8,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: lit ? 1 : .3,
      duration: const Duration(milliseconds: 300),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: .6),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
      ),
    );
  }
}

class LogoCarnalyzer extends StatelessWidget {
  final double size;
  final PaletaApp palette;

  const LogoCarnalyzer({super.key, required this.size, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CoresAplicacao.orange, CoresAplicacao.tangerine],
        ),
        borderRadius: BorderRadius.circular(size * .26),
        boxShadow: [
          BoxShadow(
            color: CoresAplicacao.orange.withValues(alpha: .35),
            blurRadius: size * .3,
            offset: Offset(0, size * .08),
          ),
        ],
      ),
      child: Center(
        child: Icon(Icons.speed_rounded, color: Colors.white, size: size * .6),
      ),
    );
  }
}

/// Abertura do app: mostra o progresso por alguns segundos e, quando os
/// dados locais estão prontos, espera um toque ou tecla para continuar.
class TelaCarregamento extends StatefulWidget {
  final bool pronto;
  final VoidCallback onContinuar;

  const TelaCarregamento({
    super.key,
    this.pronto = false,
    required this.onContinuar,
  });

  @override
  State<TelaCarregamento> createState() => _TelaCarregamentoState();
}

class _TelaCarregamentoState extends State<TelaCarregamento>
    with SingleTickerProviderStateMixin {
  // Estático para não reiniciar quando a tela é recriada após carregar.
  static double _progressoSalvo = 0;
  late final AnimationController _progresso = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
    value: _progressoSalvo,
  )..forward();

  @override
  void dispose() {
    _progressoSalvo = _progresso.value;
    _progresso.dispose();
    super.dispose();
  }

  void _continuar() {
    if (widget.pronto && _progresso.isCompleted) widget.onContinuar();
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent) _continuar();
          return KeyEventResult.handled;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _continuar,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LogoCarnalyzer(size: 84, palette: palette),
                const SizedBox(height: 18),
                Text(
                  'CARNalyzer',
                  style: TextStyle(
                    color: palette.texto,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Telemetria veicular via ESP32',
                  style: TextStyle(color: palette.textoSuave, fontSize: 13),
                ),
                const SizedBox(height: 26),
                AnimatedBuilder(
                  animation: _progresso,
                  builder: (context, _) {
                    final concluido = widget.pronto && _progresso.isCompleted;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: concluido
                          ? Text(
                              'Toque em qualquer lugar ou pressione uma tecla',
                              key: const ValueKey('continuar'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.destaque,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : SizedBox(
                              key: const ValueKey('progresso'),
                              width: 180,
                              child: Column(
                                children: [
                                  LinearProgressIndicator(
                                    value: _progresso.value,
                                    minHeight: 4,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _progresso.value < .5
                                        ? 'Preparando banco de dados local...'
                                        : 'Carregando painel...',
                                    style: TextStyle(
                                      color: palette.textoSuave,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rótulo + valor compacto usado em detalhes e resumos.
class InfoChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;
  final Color? accent;

  const InfoChip({
    super.key,
    this.icon,
    required this.label,
    required this.value,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final color = accent ?? palette.textoSuave;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.superficie,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.borda),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: palette.textoSuave,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: palette.texto,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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

/// Texto de uma linha que rola (marquee) quando não cabe na largura disponível.
/// Fica parado no começo por um tempo antes de rolar, para dar tempo de ler o
/// início, e volta ao começo ao terminar. Se o texto couber, não anima.
class TextoRolante extends StatefulWidget {
  final String texto;
  final TextStyle? estilo;
  final Duration pausaInicial;
  final Duration pausaFinal;
  final double velocidade; // pixels por segundo

  const TextoRolante(
    this.texto, {
    super.key,
    this.estilo,
    this.pausaInicial = const Duration(milliseconds: 1600),
    this.pausaFinal = const Duration(milliseconds: 900),
    this.velocidade = 34,
  });

  @override
  State<TextoRolante> createState() => _TextoRolanteState();
}

class _TextoRolanteState extends State<TextoRolante>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle = AnimationController(vsync: this);

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  void _configurar(int totalMs, bool precisaRolar) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!precisaRolar) {
        _controle.stop();
        return;
      }
      final novo = Duration(milliseconds: totalMs);
      if (_controle.duration != novo) {
        _controle.duration = novo;
        _controle.repeat();
      } else if (!_controle.isAnimating) {
        _controle.repeat();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final estilo = widget.estilo ?? DefaultTextStyle.of(context).style;
    return LayoutBuilder(
      builder: (context, constraints) {
        final larguraMax = constraints.maxWidth;
        final medida = TextPainter(
          text: TextSpan(text: widget.texto, style: estilo),
          maxLines: 1,
          textDirection: Directionality.of(context),
        )..layout();
        final larguraTexto = medida.width;
        final excesso = larguraTexto - larguraMax;

        // Quem desligou as animações no aparelho vê o texto parado.
        final semAnimacao =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        if (!larguraMax.isFinite || excesso <= 0.5 || semAnimacao) {
          _configurar(0, false);
          return Text(
            widget.texto,
            style: estilo,
            maxLines: 1,
            softWrap: false,
            overflow: excesso > 0.5 ? TextOverflow.ellipsis : TextOverflow.clip,
          );
        }

        final msRola = (excesso / widget.velocidade * 1000).round().clamp(
          600,
          8000,
        );
        final msVolta = (msRola / 2).round();
        final total =
            widget.pausaInicial.inMilliseconds +
            msRola +
            widget.pausaFinal.inMilliseconds +
            msVolta;
        _configurar(total, true);

        final pInicio = widget.pausaInicial.inMilliseconds / total;
        final pRola = msRola / total;
        final pFim = widget.pausaFinal.inMilliseconds / total;
        final pVolta = msVolta / total;

        final anim = TweenSequence<double>([
          TweenSequenceItem(tween: ConstantTween<double>(0), weight: pInicio),
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 0,
              end: 1,
            ).chain(CurveTween(curve: Curves.easeInOut)),
            weight: pRola,
          ),
          TweenSequenceItem(tween: ConstantTween<double>(1), weight: pFim),
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 1,
              end: 0,
            ).chain(CurveTween(curve: Curves.easeInOut)),
            weight: pVolta,
          ),
        ]).animate(_controle);

        return ClipRect(
          child: AnimatedBuilder(
            animation: anim,
            builder: (context, _) => Transform.translate(
              offset: Offset(-excesso * anim.value, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: larguraTexto,
                  child: Text(
                    widget.texto,
                    style: estilo,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
