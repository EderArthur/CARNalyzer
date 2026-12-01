part of '../main.dart';

typedef _SinalComparado = ({
  String nome,
  String unidade,
  int casas,
  double Function(FrameTelemetria) valor,
});

const List<_SinalComparado> _sinaisComparados = [
  (nome: 'Velocidade', unidade: 'km/h', casas: 1, valor: _velocidade),
  (nome: 'RPM', unidade: 'rpm', casas: 0, valor: _rpm),
  (nome: 'Temp. água', unidade: '°C', casas: 1, valor: _temperatura),
  (nome: 'Bateria', unidade: 'V', casas: 2, valor: _bateria),
];

double _velocidade(FrameTelemetria f) => f.speedKmh;
double _rpm(FrameTelemetria f) => f.rpm;
double _temperatura(FrameTelemetria f) => f.coolantTempC;
double _bateria(FrameTelemetria f) => f.batteryVoltage;

const _corSessaoA = CoresAplicacao.orange;
const _corSessaoB = CoresAplicacao.mint;

/// Duas sessões sobrepostas no mesmo gráfico, alinhadas pelo tempo desde o
/// início de cada gravação, com a diferença das estatísticas principais.
class ComparacaoSessoesPage extends StatefulWidget {
  final DadosRelatorioLog a;
  final DadosRelatorioLog b;

  const ComparacaoSessoesPage({super.key, required this.a, required this.b});

  @override
  State<ComparacaoSessoesPage> createState() => _ComparacaoSessoesPageState();
}

class _ComparacaoSessoesPageState extends State<ComparacaoSessoesPage> {
  int _sinal = 0;

  ({double min, double media, double max})? _stats(
    DadosRelatorioLog d,
    _SinalComparado s,
  ) {
    if (d.telemetria.isEmpty) return null;
    final v = d.telemetria.map(s.valor).toList();
    return (
      min: v.reduce(math.min),
      media: v.reduce((x, y) => x + y) / v.length,
      max: v.reduce(math.max),
    );
  }

  String _f(double? v, int casas) =>
      v == null ? '-' : v.toStringAsFixed(casas).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    final sinal = _sinaisComparados[_sinal];
    final titulo = TextStyle(
      color: palette.texto,
      fontSize: 14,
      fontWeight: FontWeight.w800,
    );

    Widget legenda(Color cor, DadosRelatorioLog d, String letra) => Row(
      children: [
        Container(
          width: 14,
          height: 4,
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Sessão $letra • ${d.log.vehicle} • ${d.log.timestamp}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.texto, fontSize: 12),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comparar sessões'),
        backgroundColor: palette.fundo,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: SelectionArea(
          child: ConteudoPagina(
            maxWidth: 880,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                legenda(_corSessaoA, widget.a, 'A'),
                const SizedBox(height: 6),
                legenda(_corSessaoB, widget.b, 'B'),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<int>(
                    segments: [
                      for (var i = 0; i < _sinaisComparados.length; i++)
                        ButtonSegment(
                          value: i,
                          label: Text(_sinaisComparados[i].nome),
                        ),
                    ],
                    selected: {_sinal},
                    onSelectionChanged: (v) => setState(() => _sinal = v.first),
                  ),
                ),
                const SizedBox(height: 12),
                CartaoSecao(
                  title: '${sinal.nome} (${sinal.unidade})',
                  icon: Icons.stacked_line_chart,
                  child: SizedBox(
                    height: 240,
                    child:
                        widget.a.telemetria.isEmpty &&
                            widget.b.telemetria.isEmpty
                        ? Center(
                            child: Text(
                              'As duas sessões não têm leituras de telemetria.',
                              style: TextStyle(color: palette.textoSuave),
                            ),
                          )
                        : CustomPaint(
                            size: Size.infinite,
                            painter: _PintorComparacao(
                              a: widget.a.telemetria,
                              b: widget.b.telemetria,
                              valor: sinal.valor,
                              grade: palette.borda,
                              texto: palette.textoSuave,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Eixo horizontal: segundos desde o início de cada gravação.',
                  style: TextStyle(color: palette.textoSuave, fontSize: 11),
                ),
                const SizedBox(height: 16),
                Text('Resumo', style: titulo),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStatePropertyAll(
                      palette.destaque.withValues(alpha: .12),
                    ),
                    columns: const [
                      DataColumn(label: Text('Sinal')),
                      DataColumn(label: Text('Média A'), numeric: true),
                      DataColumn(label: Text('Média B'), numeric: true),
                      DataColumn(label: Text('Diferença'), numeric: true),
                      DataColumn(label: Text('Máx. A'), numeric: true),
                      DataColumn(label: Text('Máx. B'), numeric: true),
                    ],
                    rows: [
                      for (final s in _sinaisComparados)
                        () {
                          final sa = _stats(widget.a, s);
                          final sb = _stats(widget.b, s);
                          final diff = sa == null || sb == null
                              ? null
                              : sb.media - sa.media;
                          return DataRow(
                            cells: [
                              DataCell(Text('${s.nome} (${s.unidade})')),
                              DataCell(Text(_f(sa?.media, s.casas))),
                              DataCell(Text(_f(sb?.media, s.casas))),
                              DataCell(
                                Text(
                                  diff == null
                                      ? '-'
                                      : '${diff >= 0 ? '+' : ''}${_f(diff, s.casas)}',
                                ),
                              ),
                              DataCell(Text(_f(sa?.max, s.casas))),
                              DataCell(Text(_f(sb?.max, s.casas))),
                            ],
                          );
                        }(),
                      DataRow(
                        cells: [
                          const DataCell(Text('Duração (s)')),
                          DataCell(Text('${widget.a.log.durationSeconds}')),
                          DataCell(Text('${widget.b.log.durationSeconds}')),
                          DataCell(
                            Text(
                              '${widget.b.log.durationSeconds - widget.a.log.durationSeconds >= 0 ? '+' : ''}'
                              '${widget.b.log.durationSeconds - widget.a.log.durationSeconds}',
                            ),
                          ),
                          const DataCell(Text('')),
                          const DataCell(Text('')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Diferença = sessão B menos sessão A.',
                  style: TextStyle(color: palette.textoSuave, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorComparacao extends CustomPainter {
  final List<FrameTelemetria> a;
  final List<FrameTelemetria> b;
  final double Function(FrameTelemetria) valor;
  final Color grade;
  final Color texto;

  _PintorComparacao({
    required this.a,
    required this.b,
    required this.valor,
    required this.grade,
    required this.texto,
  });

  List<Offset> _pontos(List<FrameTelemetria> frames) {
    if (frames.isEmpty) return const [];
    final inicio = frames.first.capturedAt;
    return [
      for (final f in frames)
        Offset(f.capturedAt.difference(inicio).inMilliseconds / 1000, valor(f)),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pa = _pontos(a), pb = _pontos(b);
    final todos = [...pa, ...pb];
    if (todos.isEmpty) return;
    final maxX = math.max(1.0, todos.map((p) => p.dx).reduce(math.max));
    var minY = todos.map((p) => p.dy).reduce(math.min);
    var maxY = todos.map((p) => p.dy).reduce(math.max);
    if (maxY - minY < 1e-6) {
      minY -= 1;
      maxY += 1;
    }
    final margem = (maxY - minY) * .08;
    minY -= margem;
    maxY += margem;

    const left = 44.0, bottom = 22.0;
    final area = Rect.fromLTRB(left, 6, size.width - 6, size.height - bottom);
    Offset mapa(Offset p) => Offset(
      area.left + p.dx / maxX * area.width,
      area.bottom - (p.dy - minY) / (maxY - minY) * area.height,
    );

    final gradePaint = Paint()
      ..color = grade.withValues(alpha: .5)
      ..strokeWidth = .6;
    for (var i = 0; i <= 4; i++) {
      final y = area.top + area.height * i / 4;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), gradePaint);
      final v = maxY - (maxY - minY) * i / 4;
      _texto(
        canvas,
        v.toStringAsFixed(v.abs() >= 100 ? 0 : 1),
        Offset(0, y - 6),
        left - 6,
      );
    }
    for (var i = 0; i <= 4; i++) {
      final x = area.left + area.width * i / 4;
      _texto(
        canvas,
        '${(maxX * i / 4).round()}s',
        Offset(x - 16, area.bottom + 4),
        32,
      );
    }

    void linha(List<Offset> pontos, Color cor) {
      if (pontos.length < 2) return;
      final path = Path()..moveTo(mapa(pontos.first).dx, mapa(pontos.first).dy);
      for (final p in pontos.skip(1)) {
        final m = mapa(p);
        path.lineTo(m.dx, m.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = cor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    linha(pa, _corSessaoA);
    linha(pb, _corSessaoB);
  }

  void _texto(Canvas canvas, String t, Offset pos, double largura) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(color: texto, fontSize: 10),
      ),
      textAlign: TextAlign.right,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: largura, maxWidth: largura);
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant _PintorComparacao old) =>
      old.a != a || old.b != b || old.valor != valor || old.grade != grade;
}
