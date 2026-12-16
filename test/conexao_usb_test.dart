import 'dart:convert';

import 'package:carnalyzer/services/diagnostico_conexao.dart';
import 'package:carnalyzer/services/esp32_usb_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usb_serial/usb_serial.dart';

void main() {
  group('DetectorJson', () {
    test('acha uma linha JSON válida mesmo dividida em pedaços', () {
      final detector = DetectorJson();
      expect(detector.adicionar(utf8.encode('{"type":"can_')), isFalse);
      expect(detector.adicionar(utf8.encode('frame","id":291}\n')), isTrue);
    });

    test('bytes sem sentido de velocidade errada não confirmam', () {
      final detector = DetectorJson();
      final lixo = [0xF0, 0x7B, 0x80, 0xFF, 0x0A, 0x7B, 0x13, 0x0A, 0x00];
      expect(detector.adicionar(lixo), isFalse);
      expect(detector.linhasInvalidas, 2);
      expect(detector.bytesRecebidos, lixo.length);
    });

    test('mensagens de texto do firmware não confirmam', () {
      final detector = DetectorJson();
      expect(
        detector.adicionar(utf8.encode('SIMULATION: fictitious telemetry\n')),
        isFalse,
      );
      expect(detector.adicionar(utf8.encode('# CAN ID=0x123\n')), isFalse);
      expect(detector.adicionar(utf8.encode('{"rpm":900}\r\n')), isTrue);
    });

    test('reiniciar descarta o pedaço pendente', () {
      final detector = DetectorJson();
      detector.adicionar(utf8.encode('{"rpm":'));
      detector.reiniciar();
      expect(detector.adicionar(utf8.encode('900}\n')), isFalse);
      expect(detector.bytesRecebidos, 5);
    });
  });

  group('ChipUsb', () {
    test('reconhece os chips comuns das placas ESP32', () {
      expect(ChipUsb.identificar(0x10C4, 0xEA60)!.nome, 'CP2102');
      expect(ChipUsb.identificar(0x10C4, 0xEA60)!.driver, UsbSerial.CP210x);
      expect(ChipUsb.identificar(0x1A86, 0x7523)!.nome, 'CH340');
      expect(ChipUsb.identificar(0x1A86, 0x7523)!.driver, UsbSerial.CH34x);
      expect(ChipUsb.identificar(0x1A86, 0x55D4)!.driver, UsbSerial.CDC);
      expect(ChipUsb.identificar(0x0403, 0x6001)!.driver, UsbSerial.FTDI);
      final nativo = ChipUsb.identificar(0x303A, 0x1001)!;
      expect(nativo.driver, UsbSerial.CDC);
      expect(nativo.nativo, isTrue);
      expect(ChipUsb.identificar(0x10C4, 0xEA60)!.nativo, isFalse);
      expect(ChipUsb.identificar(0x1234, 0x5678), isNull);
    });

    test('nome na lista inclui o chip', () {
      final placa = UsbDevice(
        '/dev/bus/usb/001/002',
        0x1A86,
        0x7523,
        'USB Serial',
        null,
        1,
        null,
        1,
      );
      expect(Esp32UsbClient.nomeDispositivo(placa), 'USB Serial (CH340)');
    });
  });

  test('diagnóstico lista os eventos com horário e meio', () {
    final diagnostico = DiagnosticoConexao.instancia
      ..limpar()
      ..relogio = () => DateTime(2026, 12, 16, 20, 30, 5);
    expect(diagnostico.texto(), contains('Nenhuma conexão com o ESP32'));
    diagnostico
      ..usb('Testando 921600 bit/s.')
      ..bluetooth('Falha ao conectar: tempo esgotado');
    final texto = diagnostico.texto(plataforma: 'Plataforma: android');
    expect(texto, contains('Plataforma: android'));
    expect(texto, contains('20:30:05 [USB] Testando 921600 bit/s.'));
    expect(texto, contains('20:30:05 [BLE] Falha ao conectar'));
    for (var i = 0; i < DiagnosticoConexao.limite + 10; i++) {
      diagnostico.usb('evento $i');
    }
    expect(diagnostico.eventos.length, DiagnosticoConexao.limite);
    diagnostico
      ..limpar()
      ..relogio = DateTime.now;
  });
}
