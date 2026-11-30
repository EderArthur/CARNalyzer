import 'dart:convert';

import 'package:carnalyzer/models/entrada_log.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/models/frame_telemetria.dart';
import 'package:archive/archive.dart';
import 'package:carnalyzer/services/log_excel.dart';
import 'package:carnalyzer/services/log_export.dart';
import 'package:carnalyzer/services/log_file_parser.dart';
import 'package:carnalyzer/services/log_report_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const log = EntradaLog(
    id: 3,
    vehicle: 'Fastback Impétus 2026',
    durationSeconds: 2,
    timestamp: '2026-11-23 22:10',
    summary: 'SIMULAÇÃO • teste',
  );
  final start = DateTime.utc(2026, 11, 24, 1, 10);
  final can = [
    FrameCan(
      logId: 3,
      capturedAt: start,
      canId: 0x38D,
      extended: false,
      remoteRequest: false,
      dlc: 8,
      dataHex: '14D834D7A4C21500',
      deviceTimestampMs: 1000,
      rawPayload: '{}',
    ),
    FrameCan(
      logId: 3,
      capturedAt: start.add(const Duration(milliseconds: 500)),
      canId: 0x18DAF110,
      extended: true,
      remoteRequest: false,
      dlc: 2,
      dataHex: '0210',
      deviceTimestampMs: 1500,
      rawPayload: '{}',
    ),
  ];
  final telemetry = [
    for (var i = 0; i < 3; i++)
      FrameTelemetria(
        logId: 3,
        capturedAt: start.add(Duration(seconds: i)),
        speedKmh: 40.5 + i,
        rpm: 1800,
        odometerKm: 1000,
        coolantTempC: 90,
        batteryVoltage: 14.1,
        rawPayload: '{}',
      ),
  ];

  test('ASC export is read back by the app importer', () async {
    final bytes = ExportadorLog.asc(log, can);
    final imported = await const LogFileParser().parse(bytes, 'export.asc');
    expect(imported.count, 2);
    expect(imported.lastSeconds - imported.firstSeconds, closeTo(.5, 1e-6));
  });

  test('CSV uses semicolon, decimal comma and UTF-8 BOM', () {
    final bytes = ExportadorLog.csvTelemetria(telemetry);
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final lines = utf8.decode(bytes.sublist(3)).trim().split('\r\n');
    expect(lines.first, startsWith('data_hora;tempo_s;velocidade_kmh'));
    expect(lines[1], contains(';40,5;'));
    expect(lines, hasLength(4));
    final canCsv = utf8.decode(ExportadorLog.csvCan(can).sublist(3));
    expect(canCsv, contains('0x18DAF110'));
    expect(canCsv, contains('14 D8 34 D7 A4 C2 15 00'));
  });

  test('PDF report is generated for multiple logs', () async {
    final bytes = await gerarRelatorioPdf([
      DadosRelatorioLog(log: log, telemetria: telemetry, can: can),
      const DadosRelatorioLog(log: log, telemetria: [], can: []),
    ]);
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('file names are safe', () {
    expect(
      ExportadorLog.nomeBase(log),
      'carnalyzer_3_fastback-impetus-2026_2026-11-23-22-10',
    );
  });

  test('Excel workbook has summary, telemetry and CAN sheets', () {
    final bytes = gerarExcelLog(
      DadosRelatorioLog(log: log, telemetria: telemetry, can: can),
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final names = archive.files.map((f) => f.name).toSet();
    expect(names, containsAll(['xl/workbook.xml', 'xl/styles.xml']));
    final workbook = String.fromCharCodes(
      archive.findFile('xl/workbook.xml')!.content,
    );
    expect(workbook, contains('Telemetria'));
    expect(workbook, contains('Frames CAN'));
    final sheet = String.fromCharCodes(
      archive.findFile('xl/worksheets/sheet3.xml')!.content,
    );
    expect(sheet, contains('0x18DAF110'));
  });
}
