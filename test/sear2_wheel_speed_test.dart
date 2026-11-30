import 'dart:convert';
import 'dart:io';

import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/models/vehicle_network_profile.dart';
import 'package:carnalyzer/services/can_telemetry_decoder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const profile = Sear2NetworkProfile();

  test('wheel speed matches independent cantools decoding of supplied BLF', () {
    final fixture =
        jsonDecode(
              File('test/fixtures/abr_38d_reference.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final row in fixture['samples'] as List) {
      final decoded = profile.decode(frame(row['data'] as String));
      expect(
        decoded['speedKmh'],
        closeTo((row['speedKmh'] as num).toDouble(), 0.00001),
      );
    }
  });

  test(
    'DBC invalid sentinel and availability flags invalidate speed immediately',
    () {
      final decoder = CanTelemetryDecoder(profile);
      expect(
        decoder.add(frame('14D834D7A4C21500'))!.speedKmh,
        closeTo(53.36, 0.001),
      );
      for (final payload in [
        'FFFF34D7A4C21500',
        '14D834D7A4C20000',
        '14D834D7A4C20800',
        '14D834D7A4C20C00',
      ]) {
        expect(decoder.add(frame(payload))!.hasSignal('speedKmh'), isFalse);
      }
    },
  );

  test(
    'speed-only frame never fabricates RPM, odometer or full telemetry records',
    () {
      final decoder = CanTelemetryDecoder(profile);
      final telemetry = decoder.add(frame('14D834D7A4C21500'))!;
      expect(telemetry.availableSignals, {'speedKmh'});
      expect(telemetry.isComplete, isFalse);
      expect(
        decoder.snapshot(DateTime.utc(2026, 1, 1, 0, 0, 6)).availableSignals,
        isEmpty,
      );
    },
  );

  test('wrong CAN format, RTR and truncated payload do not decode', () {
    expect(profile.decode(frame('14D834D7A4C21500', extended: true)), isEmpty);
    expect(profile.decode(frame('', rtr: true)), isEmpty);
    expect(profile.decode(frame('14D8', dlc: 2)), isEmpty);
  });
}

FrameCan frame(
  String data, {
  bool extended = false,
  bool rtr = false,
  int dlc = 8,
}) => FrameCan(
  logId: 1,
  capturedAt: DateTime.utc(2026),
  canId: 0x38D,
  extended: extended,
  remoteRequest: rtr,
  dlc: dlc,
  dataHex: data,
  rawPayload: '{}',
);
