import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:carnalyzer/models/dbc_catalog.dart';
import 'package:carnalyzer/services/log_analysis_controller.dart';
import 'package:carnalyzer/services/log_file_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'zoom between samples retains curve boundary context and exact held cursor value',
    () async {
      final controller = LogAnalysisController();
      final input =
          'base hex timestamps absolute\n0.0 1 38D Rx d 8 14 D8 34 D7 A4 C2 15 00\n1.0 1 38D Rx d 8 10 34 37 54 A7 05 15 00\n';
      await controller.openBytes(
        Uint8List.fromList(ascii.encode(input)),
        'zoom.asc',
      );
      final catalog = DbcCatalog.fromJson(
        File('assets/dbc/vehicle.catalog.json').readAsStringSync(),
      );
      const key = '909:0:VITESSE_VEHICULE_ROUES';
      await controller.buildTraces(catalog, {key}, 0.4, 0.6);
      expect(controller.traces[key]!.map((point) => point.seconds), [0.0, 1.0]);
      await controller.inspectCursor(catalog, {key}, 0.5);
      expect(controller.cursorValues[key]?.value, closeTo(53.36, 0.001));
      controller.dispose();
    },
  );
  test(
    'uncompressed BLF and version-2 timestamp header decode correctly',
    () async {
      final log = await const LogFileParser().parse(
        File('test/fixtures/uncompressed_v2.blf').readAsBytesSync(),
        'plain.blf',
      );
      expect(log.count, 1);
      expect(log.timeAt(0), closeTo(1.23, 0.000001));
      expect(log.frameAt(0).dataHex, '14D834D7A4C21500');
    },
  );
  test(
    'compressed BLF, including objects split across containers, matches python-can',
    () async {
      final bytes = File(
        'test/fixtures/external_reference.blf',
      ).readAsBytesSync();
      final expected =
          jsonDecode(
                File(
                  'test/fixtures/external_reference.json',
                ).readAsStringSync(),
              )
              as List;
      final log = await const LogFileParser().parse(bytes, 'capture.BLF');
      expect(log.count, expected.length);
      expect(log.channelCounts.keys.toSet(), {1, 2});
      for (var i = 0; i < log.count; i++) {
        expect(
          log.timeAt(i),
          closeTo((expected[i]['seconds'] as num).toDouble(), 0.000001),
        );
        expect(log.idAt(i), expected[i]['id']);
        expect(log.channelAt(i), expected[i]['channel']);
        expect(log.frameAt(i).dataHex, expected[i]['data']);
      }
    },
  );
  test('Vector ASCII opens the same CAN payloads and channels', () async {
    final log = await const LogFileParser().parse(
      File('test/fixtures/external_reference.asc').readAsBytesSync(),
      'capture.asc',
    );
    final expected =
        jsonDecode(
              File('test/fixtures/external_reference.json').readAsStringSync(),
            )
            as List;
    expect(log.count, expected.length);
    for (var i = 0; i < log.count; i++) {
      expect(log.frameAt(i).dataHex, expected[i]['data']);
      expect(log.channelAt(i), expected[i]['channel']);
    }
  });
  test(
    'ASCII decimal bytes, relative times, RTR and extended IDs are preserved',
    () async {
      final input =
          'base dec timestamps relative\n0.5 1 909 Rx d 2 20 216\n0.25 2 417001969x Tx r 8\n';
      final log = await const LogFileParser().parse(
        Uint8List.fromList(ascii.encode(input)),
        'capture.asci',
      );
      expect(log.count, 2);
      expect(log.timeAt(0), 0.5);
      expect(log.timeAt(1), 0.75);
      expect(log.frameAt(0).dataHex, '14D8');
      expect(log.frameAt(1).extended, isTrue);
      expect(log.frameAt(1).remoteRequest, isTrue);
      expect(log.frameAt(1).dataHex, isEmpty);
    },
  );
  test(
    'FD payloads and remote frames survive opening without pretending DBC support',
    () async {
      final log = await const LogFileParser().parse(
        File('test/fixtures/fd_reference.blf').readAsBytesSync(),
        'fd.blf',
      );
      expect(log.count, 2);
      expect(log.fdFrames, 1);
      expect(log.frameAt(0).dataHex, '000102030405060708090A0B');
      expect(log.frameAt(0).dlc, 12);
      expect(log.frameAt(1).remoteRequest, isTrue);
    },
  );
  test('bad signature, empty, truncated and bad ASCII fail clearly', () async {
    expect(
      const LogFileParser().parse(Uint8List(0), 'empty.asc'),
      throwsFormatException,
    );
    expect(
      const LogFileParser().parse(Uint8List.fromList([1, 2, 3, 4]), 'bad.blf'),
      throwsFormatException,
    );
    final bytes = File(
      'test/fixtures/external_reference.blf',
    ).readAsBytesSync();
    expect(
      const LogFileParser().parse(
        Uint8List.sublistView(bytes, 0, bytes.length - 10),
        'truncated.blf',
      ),
      throwsFormatException,
    );
    expect(
      const LogFileParser().parse(
        Uint8List.fromList(ascii.encode('0.1 1 38D Rx d 8 01')),
        'bad.asc',
      ),
      throwsFormatException,
    );
  });
  test(
    'cancelling and failing a new import preserves the previous opened file',
    () async {
      final controller = LogAnalysisController();
      expect(
        await controller.openBytes(
          File('test/fixtures/external_reference.blf').readAsBytesSync(),
          'original.blf',
        ),
        isTrue,
      );
      final old = controller.log;
      expect(
        await controller.openBytes(Uint8List.fromList([1]), 'bad.blf'),
        isFalse,
      );
      expect(controller.log, same(old));
      expect(controller.error, isNotNull);
      var cancel = false;
      final parser = LogFileParser(
        cancelled: () => cancel,
        onProgress: (_) => cancel = true,
      );
      expect(
        parser.parse(
          File('test/fixtures/external_reference.blf').readAsBytesSync(),
          'cancel.blf',
        ),
        throwsA(isA<LogImportCancelled>()),
      );
      controller.dispose();
    },
  );
  test(
    'offline curves and exact cursor keep channels separate and preserve wheel-speed values',
    () async {
      final catalog = DbcCatalog.fromJson(
        File('assets/dbc/vehicle.catalog.json').readAsStringSync(),
      );
      final controller = LogAnalysisController();
      await controller.openBytes(
        File('test/fixtures/external_reference.blf').readAsBytesSync(),
        'capture.blf',
      );
      const speed = '909:0:VITESSE_VEHICULE_ROUES';
      final log = controller.log!;
      await controller.buildTraces(
        catalog,
        {speed},
        log.firstSeconds,
        log.lastSeconds,
      );
      expect(controller.traces[speed], isNotEmpty);
      final point = controller.traces[speed]!.firstWhere(
        (point) => point.value != null,
      );
      await controller.inspectCursor(catalog, {
        speed,
      }, point.seconds + 0.000001);
      expect(
        controller.cursorValues[speed]?.value,
        closeTo(point.value!, 0.001),
      );
      controller.setChannel(2);
      expect(controller.traces, isEmpty);
      controller.closeFile();
      expect(controller.log, isNull);
      expect(controller.useFile, isFalse);
      controller.dispose();
    },
  );
  test(
    'provided full BLF indexes all 2.79 million frames and decodes the reference cursor',
    () async {
      final controller = LogAnalysisController();
      final ok = await controller.openBytes(
        File(Platform.environment['CARNALYZER_BLF_TEST']!).readAsBytesSync(),
        'Prova.blf',
      );
      expect(ok, isTrue, reason: controller.error);
      final log = controller.log!;
      expect(log.count, 2792488);
      expect(log.channelCounts.keys.toSet(), {1, 2, 3});
      final catalog = DbcCatalog.fromJson(
        File('assets/dbc/vehicle.catalog.json').readAsStringSync(),
      );
      const speed = '909:0:VITESSE_VEHICULE_ROUES';
      await controller.buildTraces(catalog, {speed}, 350, 410);
      await controller.inspectCursor(catalog, {speed}, 352.01);
      expect(controller.cursorValues[speed]?.value, closeTo(53.36, 0.001));
      expect(log.ordered, isTrue);
      expect(controller.traces[speed]!.length, lessThan(10000));
      controller.dispose();
    },
    skip: Platform.environment['CARNALYZER_BLF_TEST'] == null
        ? 'Set CARNALYZER_BLF_TEST to validate an external full log.'
        : false,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
