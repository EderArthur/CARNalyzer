import 'dart:io';
import 'dart:convert';

import 'package:carnalyzer/models/dbc_catalog.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/services/dashboard_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final text = File('assets/dbc/vehicle.catalog.json').readAsStringSync();
  test('catalog exposes all signals and decodes the known speed fixture', () {
    final catalog = DbcCatalog.fromJson(text);
    expect(catalog.signals, hasLength(1123));
    final decoded = catalog.decode(frame(909, '14D834D7A4C21500'), {
      '909:0:VITESSE_VEHICULE_ROUES',
    });
    expect(decoded.values.single.value, closeTo(53.36, 0.001));
  });
  test('catalog asset loads in the application controller', () async {
    final controller = DashboardController();
    await controller.initialize();
    expect(controller.loadError, isNull);
    expect(controller.catalog?.signals.length, 1123);
    controller.dispose();
    expect(
      (await rootBundle.load('assets/dbc/vehicle.dbc')).lengthInBytes,
      greaterThan(0),
    );
  });
  test(
    'selected readings match independent cantools BLF values for all recorded message types',
    () {
      final catalog = DbcCatalog.fromJson(text);
      final reference =
          jsonDecode(
                File(
                  'test/fixtures/dbc_catalog_reference.json',
                ).readAsStringSync(),
              )
              as List;
      var checked = 0;
      for (final row in reference) {
        final keys = (row['values'] as Map).keys
            .map(
              (name) => '${row['id']}:${row['extended'] == true ? 1 : 0}:$name',
            )
            .toSet();
        final values = catalog.decode(
          frame(
            row['id'] as int,
            row['data'] as String,
            extended: row['extended'] as bool,
          ),
          keys,
        );
        for (final entry in values.entries) {
          // Invalid enum values/ranges intentionally have no numeric reading.
          if (entry.value.value == null) continue;
          final signal = catalog.signals[entry.key]!;
          expect(
            entry.value.value,
            closeTo((row['values'][signal.name] as num).toDouble(), 0.00001),
            reason: entry.key,
          );
          checked++;
        }
      }
      expect(checked, greaterThan(100));
    },
  );
}

FrameCan frame(int id, String data, {bool extended = false}) => FrameCan(
  logId: 0,
  capturedAt: DateTime.now().toUtc(),
  canId: id,
  extended: extended,
  remoteRequest: false,
  dlc: data.length ~/ 2,
  dataHex: data,
  rawPayload: '{}',
);
