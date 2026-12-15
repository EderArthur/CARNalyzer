import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/models/entrada_log.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/models/frame_telemetria.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('shell opens the telemetry screen with SQLite', (tester) async {
    final database = await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    );
    if (database == null) {
      throw StateError('SQLite test database did not open.');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ShellPrincipal(
          isDarkMode: true,
          onThemeChanged: (_) {},
          bancoDados: database,
          logsIniciais: const [],
        ),
      ),
    );

    // O Fastback tem painel próprio, que aparece no lugar dos cartões.
    await tester.pumpAndSettle();
    expect(find.byType(PainelTelemetriaSimples), findsOneWidget);
    await tester.tap(find.text('Cartões'));
    await tester.pumpAndSettle();
    expect(find.text('RPM MOTOR'), findsOneWidget);
  });

  testWidgets('shell opens the ESP32 BLE device chooser', (tester) async {
    final database = await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    );
    if (database == null) {
      throw StateError('SQLite test database did not open.');
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ShellPrincipal(
          isDarkMode: true,
          onThemeChanged: (_) {},
          bancoDados: database,
          logsIniciais: const [],
        ),
      ),
    );

    await tester.tap(find.text('Veículo'));
    await tester.pumpAndSettle();
    final connectButton = find.text('CONECTAR ESP32 VIA BLE');
    await tester.ensureVisible(connectButton);
    await tester.tap(connectButton);
    await tester.pumpAndSettle();

    expect(find.text('Conectar ao ESP32'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testWidgets('log details show the records persisted for that log', (
    tester,
  ) async {
    var exportCalled = false;
    final log = const EntradaLog(
      id: 7,
      vehicle: 'Fastback Impétus',
      durationSeconds: 30,
      timestamp: '2026-10-25 18:00',
      summary: 'Teste de persistência',
    );
    final frame = FrameTelemetria(
      id: 11,
      logId: 7,
      capturedAt: DateTime.utc(2026, 10, 25, 21),
      speedKmh: 42,
      rpm: 1850,
      odometerKm: 14285.5,
      coolantTempC: 91,
      batteryVoltage: 14.1,
      rawPayload: '{"rpm":1850}',
    );
    final canFrame = FrameCan(
      id: 12,
      logId: 7,
      capturedAt: DateTime.utc(2026, 10, 25, 21),
      canId: 0x123,
      extended: false,
      remoteRequest: false,
      dlc: 2,
      dataHex: '0210',
      rawPayload: '{"data":"0210"}',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaginaLogs(
            logs: [log],
            onLoadFrames: (_) async => [frame],
            onLoadCanFrames: (_) async => [canFrame],
            onUpdateLog: (_) async {},
            onDeleteLog: (_) async => true,
            onExportDatabase: () async {
              exportCalled = true;
              return null;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Baixar banco SQLite (.db)'));
    await tester.pumpAndSettle();
    expect(exportCalled, isTrue);

    await tester.tap(find.text('Visualizar'));
    await tester.pumpAndSettle();
    final rawDataToggle = find.text('Ver dados persistidos (JSON)');
    await tester.ensureVisible(rawDataToggle);
    await tester.tap(rawDataToggle);
    await tester.pumpAndSettle();

    expect(find.textContaining('"log_frames"'), findsOneWidget);
    expect(find.textContaining('"id": 11'), findsOneWidget);
    expect(find.textContaining(r'\"rpm\":1850'), findsOneWidget);
    expect(find.textContaining(r'\"data\":\"0210\"'), findsOneWidget);
  });
}
