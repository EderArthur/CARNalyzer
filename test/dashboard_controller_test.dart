import 'dart:io';

import 'package:carnalyzer/models/dashboard_config.dart';
import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/services/dashboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> catalog() async =>
    File('assets/dbc/vehicle.catalog.json').readAsStringSync();

DashboardCardConfig card(
  String id, {
  DashboardDisplay display = DashboardDisplay.value,
}) => DashboardCardConfig(
  id: id,
  signalKey: '909:0:VITESSE_VEHICULE_ROUES',
  title: 'Velocidade das rodas',
  display: display,
  maximum: 180,
  decimals: 2,
);

void main() {
  test(
    'layouts and mode persist, restore, reorder and remain independent',
    () async {
      String? stored;
      final controller = DashboardController(
        onSave: (json) async => stored = json,
      );
      await controller.initialize(load: catalog);
      controller.setMode(DashboardMode.expert);
      // Começa sem os cartões padrão do Expert.
      for (final c in [...controller.cards]) {
        controller.removeCard(c.id);
      }
      controller.putCard(card('value'));
      controller.putCard(card('gauge', display: DashboardDisplay.gauge));
      controller.moveCard('gauge', -1);
      await controller.saved;
      final restored = DashboardController(savedConfig: stored);
      await restored.initialize(load: catalog);
      expect(restored.mode, DashboardMode.expert);
      expect(restored.cards.map((card) => card.id), ['gauge', 'value']);
      restored.removeCard('value');
      expect(restored.cards, hasLength(1));
      restored.setMode(DashboardMode.common);
      expect(restored.cards, hasLength(5));
      restored.setMode(DashboardMode.expert);
      expect(restored.cards.single.id, 'gauge');
      restored.restoreDefaults();
      expect(
        restored.cards.map((card) => card.id),
        expertDashboardDefaults.map((card) => card.id),
      );
      controller.dispose();
      restored.dispose();
    },
  );

  test(
    'DBC updates common and expert cards, expires and clears on source change',
    () async {
      final controller = DashboardController();
      await controller.initialize(load: catalog);
      controller.setMode(DashboardMode.expert);
      // Começa sem os cartões padrão do Expert.
      for (final c in [...controller.cards]) {
        controller.removeCard(c.id);
      }
      controller.putCard(card('value'));
      final at = DateTime.now().toUtc();
      controller.ingestFrame(
        FrameCan(
          logId: 0,
          capturedAt: at,
          canId: 909,
          extended: false,
          remoteRequest: false,
          dlc: 8,
          dataHex: '14D834D7A4C21500',
          rawPayload: '{}',
        ),
        simulation: false,
      );
      expect(
        controller.reading('metric:speedKmh', at: at)?.value,
        closeTo(53.36, 0.001),
      );
      expect(
        controller.reading('909:0:VITESSE_VEHICULE_ROUES', at: at)?.value,
        closeTo(53.36, 0.001),
      );
      expect(
        controller.reading(
          'metric:speedKmh',
          at: at.add(const Duration(seconds: 6)),
        ),
        isNull,
      );
      controller.clearReadings();
      expect(controller.history('metric:speedKmh'), isEmpty);
      expect(controller.reading('909:0:VITESSE_VEHICULE_ROUES'), isNull);
      controller.dispose();
    },
  );

  test(
    'simulation creates labeled expert values; history is bounded',
    () async {
      final controller = DashboardController();
      await controller.initialize(load: catalog);
      controller.setMode(DashboardMode.expert);
      // Começa sem os cartões padrão do Expert.
      for (final c in [...controller.cards]) {
        controller.removeCard(c.id);
      }
      controller.putCard(card('value'));
      controller.ingestTelemetry(
        const Esp32Telemetry(
          speedKmh: 30,
          rpm: 900,
          odometerKm: 10,
          coolantTempC: 90,
          batteryVoltage: 14,
        ),
        simulation: true,
      );
      expect(
        controller.reading('909:0:VITESSE_VEHICULE_ROUES')?.simulation,
        isTrue,
      );
      final start = DateTime.now().toUtc();
      for (var i = 0; i < 1000; i++) {
        controller.ingestFrame(
          FrameCan(
            logId: 0,
            capturedAt: start.add(Duration(seconds: i)),
            canId: 909,
            extended: false,
            remoteRequest: false,
            dlc: 8,
            dataHex: '14D834D7A4C21500',
            rawPayload: '{}',
          ),
          simulation: false,
        );
      }
      expect(controller.history('metric:speedKmh'), hasLength(120));
      controller.dispose();
    },
  );

  test(
    'corrupt preferences fall back; unsupported signals and excess cards are rejected',
    () async {
      final controller = DashboardController(savedConfig: 'not-json');
      await controller.initialize(load: catalog);
      expect(controller.cards, hasLength(5));
      expect(controller.saveError, isNotNull);
      controller.setMode(DashboardMode.expert);
      // Começa sem os cartões padrão do Expert.
      for (final c in [...controller.cards]) {
        controller.removeCard(c.id);
      }
      for (var i = 0; i < 12; i++) {
        controller.putCard(card('$i'));
      }
      expect(() => controller.putCard(card('excess')), throwsFormatException);
      expect(
        () => controller.putCard(
          const DashboardCardConfig(
            id: 'bad',
            signalKey: 'unknown',
            title: 'Invalid',
            display: DashboardDisplay.value,
          ),
        ),
        throwsFormatException,
      );
      controller.dispose();
    },
  );

  test(
    'frames received during DBC loading are decoded once catalog is ready',
    () async {
      final controller = DashboardController();
      controller.ingestFrame(
        FrameCan(
          logId: 0,
          capturedAt: DateTime.now().toUtc(),
          canId: 909,
          extended: false,
          remoteRequest: false,
          dlc: 8,
          dataHex: '14D834D7A4C21500',
          rawPayload: '{}',
        ),
        simulation: false,
      );
      await controller.initialize(load: catalog);
      expect(
        controller.reading('metric:speedKmh')?.value,
        closeTo(53.36, 0.001),
      );
      controller.dispose();
    },
  );
}
