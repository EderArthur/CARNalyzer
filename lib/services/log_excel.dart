import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/entrada_log.dart';
import 'log_report_pdf.dart';

/// Gera uma planilha .xlsx formatada (cabeçalho colorido, colunas ajustadas,
/// primeira linha fixa) com o resumo, a telemetria e os frames CAN de uma
/// sessão. Escrito direto em Office Open XML, sem dependências extras.
Uint8List gerarExcelLog(DadosRelatorioLog dados) {
  final log = dados.log;
  final t = dados.telemetria;
  final inicio = t.isEmpty ? null : t.first.capturedAt;

  final resumo = _Planilha('Resumo', [26, 34], congelar: false)
    ..linha([_Celula.texto('CARNalyzer - Relatório da sessão', _Estilo.titulo)])
    ..linha([])
    ..linha([
      _Celula.texto('Veículo', _Estilo.rotulo),
      _Celula.texto(log.vehicle),
    ])
    ..linha([
      _Celula.texto('Data', _Estilo.rotulo),
      _Celula.texto(log.timestamp),
    ])
    ..linha([
      _Celula.texto('Duração', _Estilo.rotulo),
      _Celula.texto(_duracao(log.durationSeconds)),
    ])
    ..linha([
      _Celula.texto('Estado', _Estilo.rotulo),
      _Celula.texto(_status(log)),
    ])
    ..linha([
      _Celula.texto('Origem', _Estilo.rotulo),
      _Celula.texto(
        log.sourceDevice == 'simulation'
            ? 'Simulação'
            : log.sourceDevice ?? '-',
      ),
    ])
    ..linha([
      _Celula.texto('Resumo', _Estilo.rotulo),
      _Celula.texto(log.summary),
    ])
    ..linha([
      _Celula.texto('Leituras de telemetria', _Estilo.rotulo),
      _Celula.numero(t.length, _Estilo.inteiro),
    ])
    ..linha([
      _Celula.texto('Frames CAN', _Estilo.rotulo),
      _Celula.numero(dados.can.length, _Estilo.inteiro),
    ]);

  if (t.isNotEmpty) {
    resumo
      ..linha([])
      ..linha([
        _Celula.texto('Sinal', _Estilo.cabecalho),
        _Celula.texto('Mínimo', _Estilo.cabecalho),
        _Celula.texto('Média', _Estilo.cabecalho),
        _Celula.texto('Máximo', _Estilo.cabecalho),
      ]);
    for (final (nome, valores, estilo) in [
      ('Velocidade (km/h)', t.map((f) => f.speedKmh), _Estilo.decimal1),
      ('RPM', t.map((f) => f.rpm), _Estilo.inteiro),
      (
        'Temperatura da água (°C)',
        t.map((f) => f.coolantTempC),
        _Estilo.decimal1,
      ),
      ('Bateria (V)', t.map((f) => f.batteryVoltage), _Estilo.decimal2),
    ]) {
      final lista = valores.toList();
      final soma = lista.fold<double>(0, (a, b) => a + b);
      resumo.linha([
        _Celula.texto(nome),
        _Celula.numero(lista.reduce((a, b) => a < b ? a : b), estilo),
        _Celula.numero(soma / lista.length, estilo),
        _Celula.numero(lista.reduce((a, b) => a > b ? a : b), estilo),
      ]);
    }
    resumo.larguras = [26, 14, 14, 14];
  }

  final telemetria = _Planilha('Telemetria', [22, 10, 16, 10, 14, 16, 12])
    ..linha([
      for (final h in [
        'Data e hora',
        'Tempo (s)',
        'Velocidade (km/h)',
        'RPM',
        'Odômetro (km)',
        'Temp. água (°C)',
        'Bateria (V)',
      ])
        _Celula.texto(h, _Estilo.cabecalho),
    ]);
  for (final f in t) {
    telemetria.linha([
      _Celula.texto(_dataHora(f.capturedAt)),
      _Celula.numero(
        f.capturedAt.difference(inicio!).inMilliseconds / 1000,
        _Estilo.decimal3,
      ),
      _Celula.numero(f.speedKmh, _Estilo.decimal1),
      _Celula.numero(f.rpm, _Estilo.inteiro),
      _Celula.numero(f.odometerKm, _Estilo.decimal2),
      _Celula.numero(f.coolantTempC, _Estilo.decimal1),
      _Celula.numero(f.batteryVoltage, _Estilo.decimal2),
    ]);
  }

  final can = _Planilha('Frames CAN', [22, 14, 12, 11, 6, 6, 26])
    ..linha([
      for (final h in [
        'Data e hora',
        'Relógio ESP32 (ms)',
        'ID',
        'Tipo',
        'RTR',
        'DLC',
        'Dados (hex)',
      ])
        _Celula.texto(h, _Estilo.cabecalho),
    ]);
  for (final f in dados.can) {
    can.linha([
      _Celula.texto(_dataHora(f.capturedAt)),
      f.deviceTimestampMs == null
          ? _Celula.texto('')
          : _Celula.numero(f.deviceTimestampMs!, _Estilo.inteiro),
      _Celula.texto(f.formattedCanId),
      _Celula.texto(f.extended ? 'Estendido' : 'Padrão'),
      _Celula.texto(f.remoteRequest ? 'Sim' : 'Não'),
      _Celula.numero(f.dlc, _Estilo.inteiro),
      _Celula.texto(
        [
          for (var i = 0; i + 1 < f.dataHex.length; i += 2)
            f.dataHex.substring(i, i + 2),
        ].join(' ').toUpperCase(),
      ),
    ]);
  }

  return _montarXlsx([resumo, telemetria, can]);
}

// ---------------------------------------------------------------------------

String _duracao(int s) =>
    '${(s ~/ 3600).toString().padLeft(2, '0')}:'
    '${(s % 3600 ~/ 60).toString().padLeft(2, '0')}:'
    '${(s % 60).toString().padLeft(2, '0')}';

String _dataHora(DateTime value) {
  final l = value.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} '
      '${two(l.hour)}:${two(l.minute)}:${two(l.second)}.'
      '${l.millisecond.toString().padLeft(3, '0')}';
}

String _status(EntradaLog log) => switch (log.status) {
  EntradaLog.recordingStatus => 'Gravando',
  EntradaLog.interruptedStatus => 'Interrompido',
  _ => 'Concluído',
};

/// Índices dos estilos definidos em [_estilosXml].
enum _Estilo {
  padrao,
  cabecalho,
  decimal1,
  inteiro,
  decimal2,
  titulo,
  rotulo,
  decimal3,
}

class _Celula {
  final String? texto;
  final num? numero;
  final _Estilo estilo;

  const _Celula.texto(this.texto, [this.estilo = _Estilo.padrao])
    : numero = null;
  const _Celula.numero(this.numero, [this.estilo = _Estilo.padrao])
    : texto = null;
}

class _Planilha {
  final String nome;
  List<double> larguras;
  final bool congelar;
  final List<List<_Celula>> linhas = [];

  _Planilha(this.nome, this.larguras, {this.congelar = true});

  void linha(List<_Celula> celulas) => linhas.add(celulas);
}

String _xml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _coluna(int index) {
  var n = index + 1;
  var s = '';
  while (n > 0) {
    final r = (n - 1) % 26;
    s = String.fromCharCode(65 + r) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

String _planilhaXml(_Planilha p) {
  final b = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
    )
    ..write('<sheetViews><sheetView workbookViewId="0">');
  if (p.congelar) {
    b.write(
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>',
    );
  }
  b
    ..write('</sheetView></sheetViews><cols>')
    ..writeAll([
      for (var i = 0; i < p.larguras.length; i++)
        '<col min="${i + 1}" max="${i + 1}" width="${p.larguras[i]}" customWidth="1"/>',
    ])
    ..write('</cols><sheetData>');
  for (var r = 0; r < p.linhas.length; r++) {
    b.write('<row r="${r + 1}">');
    final linha = p.linhas[r];
    for (var c = 0; c < linha.length; c++) {
      final cel = linha[c];
      final ref = '${_coluna(c)}${r + 1}';
      final s = cel.estilo.index;
      if (cel.numero != null) {
        b.write('<c r="$ref" s="$s"><v>${cel.numero}</v></c>');
      } else {
        b.write(
          '<c r="$ref" s="$s" t="inlineStr"><is><t xml:space="preserve">'
          '${_xml(cel.texto ?? '')}</t></is></c>',
        );
      }
    }
    b.write('</row>');
  }
  b.write('</sheetData></worksheet>');
  return b.toString();
}

const _estilosXml =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<numFmts count="3">'
    '<numFmt numFmtId="164" formatCode="0.0"/>'
    '<numFmt numFmtId="165" formatCode="0.00"/>'
    '<numFmt numFmtId="166" formatCode="0.000"/>'
    '</numFmts>'
    '<fonts count="4">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
    '<font><b/><sz val="15"/><color rgb="FF001E50"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><color rgb="FF001E50"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="3">'
    '<fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill>'
    '<fill><patternFill patternType="solid"><fgColor rgb="FF243782"/>'
    '<bgColor indexed="64"/></patternFill></fill>'
    '</fills>'
    '<borders count="2">'
    '<border><left/><right/><top/><bottom/><diagonal/></border>'
    '<border><left/><right/><top/><bottom style="thin"><color rgb="FFCDD5E3"/>'
    '</bottom><diagonal/></border>'
    '</borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="8">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1">'
    '<alignment horizontal="center" vertical="center"/></xf>'
    '<xf numFmtId="164" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1"/>'
    '<xf numFmtId="1" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1"/>'
    '<xf numFmtId="165" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1"/>'
    '<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
    '<xf numFmtId="0" fontId="3" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
    '<xf numFmtId="166" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1"/>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';

Uint8List _montarXlsx(List<_Planilha> planilhas) {
  final n = planilhas.length;
  final archive = Archive()
    ..addFile(
      ArchiveFile.string(
        '[Content_Types].xml',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="xml" ContentType="application/xml"/>'
            '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
            '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
            '${[for (var i = 1; i <= n; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}'
            '</Types>',
      ),
    )
    ..addFile(
      ArchiveFile.string(
        '_rels/.rels',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
            '</Relationships>',
      ),
    )
    ..addFile(
      ArchiveFile.string(
        'xl/workbook.xml',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
            'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            '<sheets>${[for (var i = 1; i <= n; i++) '<sheet name="${_xml(planilhas[i - 1].nome)}" sheetId="$i" r:id="rId$i"/>'].join()}</sheets>'
            '</workbook>',
      ),
    )
    ..addFile(
      ArchiveFile.string(
        'xl/_rels/workbook.xml.rels',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '${[for (var i = 1; i <= n; i++) '<Relationship Id="rId$i" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}'
            '<Relationship Id="rId${n + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
            '</Relationships>',
      ),
    )
    ..addFile(ArchiveFile.string('xl/styles.xml', _estilosXml));
  for (var i = 0; i < n; i++) {
    archive.addFile(
      ArchiveFile.string(
        'xl/worksheets/sheet${i + 1}.xml',
        _planilhaXml(planilhas[i]),
      ),
    );
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}
