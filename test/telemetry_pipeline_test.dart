import 'dart:convert';

import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/models/frame_can.dart';
import 'package:carnalyzer/models/vehicle_network_profile.dart';
import 'package:carnalyzer/services/ble_line_decoder.dart';
import 'package:carnalyzer/services/can_telemetry_decoder.dart';
import 'package:carnalyzer/services/telemetry_simulator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BLE handles fragmented UTF-8 and multiple lines per notification', () {
    final decoder = BleLineDecoder();
    final bytes = utf8.encode('{"nome":"veículo"}\r\n{"rpm":900}\n');
    final split = bytes.indexOf(0xC3) + 1;
    expect(decoder.add(bytes.sublist(0, split)), isEmpty);
    expect(decoder.add(bytes.sublist(split)), [
      '{"nome":"veículo"}',
      '{"rpm":900}',
    ]);
  });

  test('BLE discards the full oversized line and recovers at newline', () {
    final decoder = BleLineDecoder(maxPacketBytes: 4);
    expect(decoder.add(utf8.encode('12345')), isEmpty);
    expect(decoder.add(utf8.encode('{}\nOK\n')), ['OK']);
    expect(decoder.rejectedPackets, 1);
    expect(decoder.add([0xFF, 10]), isEmpty);
    expect(decoder.rejectedPackets, 2);
  });

  test(
    'simulation completes repeatable driving cycles with increasing mileage',
    () {
      final simulator = TelemetrySimulator();
      double lastOdometer = 0;
      final speeds = <double>[];
      for (var index = 0; index < 241; index++) {
        final json =
            jsonDecode(utf8.decode(simulator.nextPacket()))
                as Map<String, dynamic>;
        final telemetry = Esp32Telemetry.fromJson(json);
        expect(json['source'], 'simulation');
        expect(telemetry.speedKmh, inInclusiveRange(0, 121));
        expect(telemetry.odometerKm, greaterThanOrEqualTo(lastOdometer));
        lastOdometer = telemetry.odometerKm;
        speeds.add(telemetry.speedKmh);
      }
      final picoVelocidade = speeds.reduce((a, b) => a > b ? a : b);
      expect(speeds.first, closeTo(0, 0.001));
      expect(picoVelocidade, closeTo(120, 1));
      expect(speeds.last, lessThan(20));
    },
  );

  test('non-finite telemetry is rejected', () {
    expect(
      () => Esp32Telemetry.fromJson({
        'speedKmh': double.nan,
        'rpm': 900,
        'odometerKm': 10,
        'coolantTempC': 90,
        'batteryVoltage': 14,
      }),
      throwsFormatException,
    );
  });

  test('SEAR2 ignores frames without a mapped signal', () {
    expect(
      CanTelemetryDecoder(const Sear2NetworkProfile()).add(_frame(1, 0)),
      isNull,
    );
  });

  test(
    'CAN aggregation exposes only fresh signals and resets between connections',
    () {
      final decoder = CanTelemetryDecoder(
        MappedVehicleNetworkProfile(
          name: 'test fixture, not a vehicle mapping',
          isValidated: true,
          decoders: {
            1: (_) => {'speedKmh': 45, 'rpm': 1800},
            2: (_) => {
              'odometerKm': 10,
              'coolantTempC': 90,
              'batteryVoltage': 14,
            },
          },
        ),
      );
      expect(decoder.add(_frame(1, 0))!.availableSignals, {'speedKmh', 'rpm'});
      expect(decoder.add(_frame(2, 6))!.hasSignal('speedKmh'), isFalse);
      expect(decoder.add(_frame(1, 7))?.speedKmh, 45);
      decoder.reset();
      expect(decoder.add(_frame(2, 8))!.hasSignal('speedKmh'), isFalse);
    },
  );
}

FrameCan _frame(int id, int second) => FrameCan(
  logId: 1,
  capturedAt: DateTime.utc(2026, 1, 1, 0, 0, second),
  canId: id,
  extended: false,
  remoteRequest: false,
  dlc: 0,
  dataHex: '',
  rawPayload: '{}',
);
