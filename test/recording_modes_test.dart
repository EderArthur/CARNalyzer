import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:carnalyzer/data/banco_dados_local.dart';
import 'package:carnalyzer/main.dart';
import 'package:carnalyzer/services/esp32_ble_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:universal_ble/universal_ble.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('normal mode cannot start recording without an ESP32', (
    tester,
  ) async {
    _prepararTela(tester);
    final db = (await tester.runAsync(
      () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
    ))!;
    await tester.pumpWidget(
      MaterialApp(
        home: ShellPrincipal(
          isDarkMode: true,
          onThemeChanged: (_) {},
          bancoDados: db,
          logsIniciais: const [],
        ),
      ),
    );
    await tester.ensureVisible(find.text('INICIAR'));
    await tester.tap(find.text('INICIAR'));
    await tester.pump();
    expect(find.textContaining('Conecte o ESP32 para iniciar'), findsOneWidget);
    expect(find.textContaining('GRAVANDO'), findsNothing);
    expect(await tester.runAsync(db.listarLogs), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.fechar);
  });

  testWidgets(
    'normal BLE records real frames, decodes speed and streams a pausable preview',
    (tester) async {
      _prepararTela(tester, tamanho: const Size(390, 1400));
      final db = (await tester.runAsync(
        () => BancoDadosLocal.abrir(caminho: inMemoryDatabasePath),
      ))!;
      final ble = FakeBleClient();
      await tester.pumpWidget(
        MaterialApp(
          home: ShellPrincipal(
            isDarkMode: true,
            onThemeChanged: (_) {},
            bancoDados: db,
            logsIniciais: const [],
            bleClient: ble,
          ),
        ),
      );
      await tester.tap(find.text('Veículo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('CONECTAR ESP32 VIA BLE'));
      await tester.tap(find.text('CONECTAR ESP32 VIA BLE'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buscar dispositivos'));
      await tester.pump();
      await tester.tap(find.text('Test ESP32'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Telemetria'));
      await tester.pumpAndSettle();
      // O Fastback tem painel próprio; aqui o teste confere os cartões.
      await tester.tap(find.text('Cartões'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('INICIAR'));
      await tester.tap(find.text('INICIAR'));
      await flush(tester);
      expect(find.textContaining('GRAVANDO'), findsOneWidget);
      ble.send('14D834D7A4C21500');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 850));
      expect(
        tester.widget<CartaoMedidor>(find.byType(CartaoMedidor).first).value,
        closeTo(53.36, 0.001),
      );
      expect(find.text('—'), findsNWidgets(4));
      await tester.tap(find.text('Frames ao vivo'));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'• 0x38D$')), findsOneWidget);
      expect(find.text('14D834D7A4C21500'), findsOneWidget);
      await tester.tap(find.text('Pausar'));
      await tester.pump();
      ble.send('10343754A7051500');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await flush(tester);
      expect(find.text('10343754A7051500'), findsNothing);
      expect(find.textContaining('2 recebidos'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pump();
      expect(find.text('10343754A7051500'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0x123');
      await tester.pump();
      expect(find.text('10343754A7051500'), findsNothing);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('PARAR'));
      await tester.tap(find.text('PARAR'));
      await flush(tester);
      final logs = (await tester.runAsync(db.listarLogs))!;
      expect(logs, hasLength(1));
      expect(logs.single.sourceDevice, 'Test ESP32');
      expect(
        (await tester.runAsync(() => db.listarFramesCan(logs.single.id!)))!,
        hasLength(2),
      );
      // The raw frames retain the partial signal; missing metrics are never saved as zeros.
      expect(
        (await tester.runAsync(() => db.listarFrames(logs.single.id!)))!,
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.fechar);
      await ble.close();
    },
  );
}

Future<void> flush(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pump();
}

class FakeBleClient extends Esp32BleClient {
  final _scan = StreamController<BleDevice>.broadcast();
  final _data = StreamController<Uint8List>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  @override
  Stream<BleDevice> get scanResults => _scan.stream;
  @override
  Future<void> startScan() async =>
      _scan.add(BleDevice(deviceId: 'test-device', name: 'Test ESP32'));
  @override
  Future<void> stopScan() async {}
  @override
  Future<void> connect(BleDevice device) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Stream<bool> connectionChanges(String deviceId) => _connection.stream;
  @override
  Stream<Uint8List> telemetryStream(String deviceId) => _data.stream;
  void send(String data) => _data.add(
    Uint8List.fromList(
      utf8.encode(
        '${jsonEncode({'type': 'can_frame', 'id': 0x38D, 'extended': false, 'rtr': false, 'dlc': 8, 'data': data, 'timestampMs': 12000})}\n',
      ),
    ),
  );
  Future<void> close() async {
    await _scan.close();
    await _data.close();
    await _connection.close();
  }
}

/*
Janela alta o bastante para o botão flutuante do Modo Painel não ficar em
cima do INICIAR, e animações desligadas para o texto rolante da faixa de
status não impedir o pumpAndSettle.
*/
void _prepararTela(
  WidgetTester tester, {
  Size tamanho = const Size(800, 1200),
}) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
