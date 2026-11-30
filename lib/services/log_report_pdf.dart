import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/entrada_log.dart';
import '../models/frame_can.dart';
import '../models/frame_telemetria.dart';

/// Uma sessão com os frames carregados, pronta para o relatório.
class DadosRelatorioLog {
  final EntradaLog log;
  final List<FrameTelemetria> telemetria;
  final List<FrameCan> can;

  const DadosRelatorioLog({
    required this.log,
    required this.telemetria,
    required this.can,
  });
}

class _Estatistica {
  final double min;
  final double media;
  final double max;

  const _Estatistica(this.min, this.media, this.max);

  static _Estatistica? de(Iterable<double> values) {
    var count = 0;
    var sum = 0.0;
    var lo = double.infinity;
    var hi = double.negativeInfinity;
    for (final v in values) {
      if (!v.isFinite) continue;
      count++;
      sum += v;
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
    return count == 0 ? null : _Estatistica(lo, sum / count, hi);
  }
}

const _laranja = PdfColor.fromInt(0xFFFF6A00);
const _azul = PdfColor.fromInt(0xFF243782);
const _azulEscuro = PdfColor.fromInt(0xFF001E50);
const _cinza = PdfColor.fromInt(0xFF75787B);
const _cinzaClaro = PdfColor.fromInt(0xFFF1F5FB);
const _borda = PdfColor.fromInt(0xFFCDD5E3);

/// Fontes padrão do PDF só cobrem Latin-1; troca o resto por equivalentes.
String _t(String text) {
  final replaced = text
      .replaceAll('•', '-')
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('…', '...');
  return String.fromCharCodes(replaced.runes.map((r) => r <= 0xFF ? r : 0x3F));
}

String _duracao(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String _num(double v, int d) => v.toStringAsFixed(d).replaceAll('.', ',');

String _dataHora(DateTime value) {
  final l = value.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
}

String _status(EntradaLog log) => switch (log.status) {
  EntradaLog.recordingStatus => 'Gravando',
  EntradaLog.interruptedStatus => 'Interrompido',
  _ => 'Concluido',
};

/// Gera um PDF com uma página de resumo e um relatório por sessão.
Future<Uint8List> gerarRelatorioPdf(List<DadosRelatorioLog> itens) async {
  final geradoEm = DateTime.now();
  final doc = pw.Document(
    title: 'Relatorio CARNalyzer',
    author: 'CARNalyzer',
    creator: 'CARNalyzer',
  );

  final header = const pw.TextStyle(
    fontSize: 9,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.white,
  );
  const cell = pw.TextStyle(fontSize: 8.5);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
      header: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _laranja, width: 2)),
        ),
        child: pw.Row(
          children: [
            pw.Text(
              'CARNalyzer',
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: _azulEscuro,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Text(
              'Relatorio de sessoes de telemetria',
              style: const pw.TextStyle(fontSize: 9, color: _cinza),
            ),
            pw.Spacer(),
            pw.Text(
              'Gerado em ${_dataHora(geradoEm)}',
              style: const pw.TextStyle(fontSize: 8, color: _cinza),
            ),
          ],
        ),
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Pagina ${context.pageNumber} de ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: _cinza),
        ),
      ),
      build: (context) => [
        pw.Text(
          'Resumo',
          style: const pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: _azulEscuro,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          _t(
            '${itens.length} sessão(ões) • '
            'tempo total ${_duracao(itens.fold(0, (s, i) => s + i.log.durationSeconds))} • '
            '${itens.fold(0, (s, i) => s + i.telemetria.length)} leituras de telemetria • '
            '${itens.fold(0, (s, i) => s + i.can.length)} frames CAN',
          ),
          style: const pw.TextStyle(fontSize: 10, color: _cinza),
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: [
            'ID',
            'Veiculo',
            'Data',
            'Duracao',
            'Estado',
            'Telemetria',
            'CAN',
          ],
          data: [
            for (final i in itens)
              [
                '${i.log.id ?? '-'}',
                _t(i.log.vehicle),
                _t(i.log.timestamp),
                _duracao(i.log.durationSeconds),
                _status(i.log),
                '${i.telemetria.length}',
                '${i.can.length}',
              ],
          ],
          headerStyle: header,
          headerDecoration: const pw.BoxDecoration(color: _azul),
          cellStyle: cell,
          oddRowDecoration: const pw.BoxDecoration(color: _cinzaClaro),
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(color: _borda, width: .5),
          ),
          cellAlignments: {
            0: pw.Alignment.center,
            3: pw.Alignment.center,
            5: pw.Alignment.centerRight,
            6: pw.Alignment.centerRight,
          },
        ),
        for (final item in itens) ..._secaoLog(item, header, cell),
      ],
    ),
  );

  return doc.save();
}

List<pw.Widget> _secaoLog(
  DadosRelatorioLog item,
  pw.TextStyle header,
  pw.TextStyle cell,
) {
  final log = item.log;
  final t = item.telemetria;
  final stats = <(String, String, int, _Estatistica?)>[
    ('Velocidade', 'km/h', 1, _Estatistica.de(t.map((f) => f.speedKmh))),
    ('RPM', 'rpm', 0, _Estatistica.de(t.map((f) => f.rpm))),
    (
      'Temperatura da agua',
      'C',
      1,
      _Estatistica.de(t.map((f) => f.coolantTempC)),
    ),
    ('Bateria', 'V', 2, _Estatistica.de(t.map((f) => f.batteryVoltage))),
  ];
  final odometro = t.isEmpty
      ? null
      : (t.last.odometerKm - t.first.odometerKm).abs();

  final canCount = <String, int>{};
  for (final f in item.can) {
    canCount[f.formattedCanId] = (canCount[f.formattedCanId] ?? 0) + 1;
  }
  final topCan = canCount.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return [
    pw.NewPage(),
    pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _cinzaClaro,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borda),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            _t(log.vehicle),
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              color: _azulEscuro,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 18,
            runSpacing: 4,
            children: [
              _campo('Sessao', '#${log.id ?? '-'}'),
              _campo('Data', _t(log.timestamp)),
              _campo('Duracao', _duracao(log.durationSeconds)),
              _campo('Estado', _status(log)),
              _campo(
                'Origem',
                log.sourceDevice == 'simulation'
                    ? 'Simulacao'
                    : _t(log.sourceDevice ?? '-'),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            _t(log.summary),
            style: const pw.TextStyle(fontSize: 9, color: _cinza),
          ),
        ],
      ),
    ),
    pw.SizedBox(height: 14),
    _titulo('Estatisticas da telemetria'),
    if (t.isEmpty)
      _vazio('Nenhuma leitura de telemetria foi gravada nesta sessao.')
    else ...[
      pw.TableHelper.fromTextArray(
        headers: ['Sinal', 'Minimo', 'Media', 'Maximo'],
        data: [
          for (final (name, unit, d, s) in stats)
            [
              name,
              s == null ? '-' : '${_num(s.min, d)} $unit',
              s == null ? '-' : '${_num(s.media, d)} $unit',
              s == null ? '-' : '${_num(s.max, d)} $unit',
            ],
          if (odometro != null)
            ['Distancia percorrida', '', '${_num(odometro, 2)} km', ''],
        ],
        headerStyle: header,
        headerDecoration: const pw.BoxDecoration(color: _azul),
        cellStyle: cell,
        oddRowDecoration: const pw.BoxDecoration(color: _cinzaClaro),
        cellAlignments: {
          1: pw.Alignment.centerRight,
          2: pw.Alignment.centerRight,
          3: pw.Alignment.centerRight,
        },
      ),
      pw.SizedBox(height: 14),
      if (t.length >= 2)
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: _grafico(
                'Velocidade (km/h)',
                t,
                (f) => f.speedKmh,
                _laranja,
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(child: _grafico('RPM', t, (f) => f.rpm, _azul)),
          ],
        ),
    ],
    pw.SizedBox(height: 14),
    _titulo('Frames CAN (${item.can.length})'),
    if (item.can.isEmpty)
      _vazio('Nenhum frame CAN foi recebido nesta sessao.')
    else
      pw.TableHelper.fromTextArray(
        headers: ['ID', 'Ocorrencias', '% do total'],
        data: [
          for (final e in topCan.take(12))
            [
              e.key,
              '${e.value}',
              '${_num(e.value * 100 / item.can.length, 1)} %',
            ],
        ],
        headerStyle: header,
        headerDecoration: const pw.BoxDecoration(color: _azul),
        cellStyle: cell,
        oddRowDecoration: const pw.BoxDecoration(color: _cinzaClaro),
        cellAlignments: {
          1: pw.Alignment.centerRight,
          2: pw.Alignment.centerRight,
        },
      ),
    if (t.isNotEmpty) ...[
      pw.SizedBox(height: 14),
      _titulo(
        t.length > 40
            ? 'Amostra das leituras (40 de ${t.length}, distribuidas na sessao)'
            : 'Leituras (${t.length})',
      ),
      pw.TableHelper.fromTextArray(
        headers: [
          'Horario',
          'km/h',
          'RPM',
          'Odometro km',
          'Temp. C',
          'Bateria V',
        ],
        data: [
          for (final f in _amostra(t, 40))
            [
              _dataHora(f.capturedAt),
              _num(f.speedKmh, 1),
              _num(f.rpm, 0),
              _num(f.odometerKm, 2),
              _num(f.coolantTempC, 1),
              _num(f.batteryVoltage, 2),
            ],
        ],
        headerStyle: header,
        headerDecoration: const pw.BoxDecoration(color: _azul),
        cellStyle: const pw.TextStyle(fontSize: 8),
        oddRowDecoration: const pw.BoxDecoration(color: _cinzaClaro),
        cellAlignments: {
          for (var i = 1; i < 6; i++) i: pw.Alignment.centerRight,
        },
      ),
    ],
  ];
}

List<T> _amostra<T>(List<T> values, int max) {
  if (values.length <= max) return values;
  final step = (values.length - 1) / (max - 1);
  return [for (var i = 0; i < max; i++) values[(i * step).round()]];
}

pw.Widget _campo(String label, String value) => pw.RichText(
  text: pw.TextSpan(
    children: [
      pw.TextSpan(
        text: '$label: ',
        style: const pw.TextStyle(fontSize: 9, color: _cinza),
      ),
      pw.TextSpan(
        text: value,
        style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      ),
    ],
  ),
);

pw.Widget _titulo(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 6),
  child: pw.Text(
    text,
    style: const pw.TextStyle(
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: _azulEscuro,
    ),
  ),
);

pw.Widget _vazio(String text) =>
    pw.Text(text, style: const pw.TextStyle(fontSize: 9, color: _cinza));

List<double> _escala(double lo, double hi, {int partes = 4}) {
  if (hi <= lo) hi = lo + 1;
  final raw = (hi - lo) / partes;
  final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final norm = raw / mag;
  final step =
      (norm <= 1
          ? 1
          : norm <= 2
          ? 2
          : norm <= 5
          ? 5
          : 10) *
      mag;
  final start = (lo / step).floor() * step;
  final end = (hi / step).ceil() * step;
  return [for (var v = start; v <= end + step / 2; v += step) v];
}

pw.Widget _grafico(
  String titulo,
  List<FrameTelemetria> frames,
  double Function(FrameTelemetria) value,
  PdfColor color,
) {
  final start = frames.first.capturedAt;
  final points = [
    for (final f in _amostra(frames, 300))
      pw.PointChartValue(
        f.capturedAt.difference(start).inMilliseconds / 1000,
        value(f),
      ),
  ];
  final ys = points.map((p) => p.y);
  final xs = points.map((p) => p.x);
  final yAxis = _escala(math.min(0, ys.reduce(math.min)), ys.reduce(math.max));
  final xAxis = _escala(0, xs.reduce(math.max));

  return pw.Container(
    padding: const pw.EdgeInsets.all(8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _borda),
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          titulo,
          style: const pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.SizedBox(
          height: 130,
          child: pw.Chart(
            grid: pw.CartesianGrid(
              xAxis: pw.FixedAxis(
                xAxis,
                format: (v) => '${v.round()}s',
                textStyle: const pw.TextStyle(fontSize: 7, color: _cinza),
                divisions: true,
                divisionsColor: _borda,
              ),
              yAxis: pw.FixedAxis(
                yAxis,
                format: (v) => v.round().toString(),
                textStyle: const pw.TextStyle(fontSize: 7, color: _cinza),
                divisions: true,
                divisionsColor: _borda,
              ),
            ),
            datasets: [
              pw.LineDataSet(
                data: points,
                drawPoints: false,
                color: color,
                lineWidth: 1.2,
                drawSurface: true,
                surfaceOpacity: .12,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
