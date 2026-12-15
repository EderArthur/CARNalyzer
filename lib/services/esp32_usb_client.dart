import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:usb_serial/usb_serial.dart';

/*
Conexão com o ESP32 pelo cabo USB (Android com USB OTG). O firmware manda
pela serial as mesmas linhas JSON que manda pelo Bluetooth, a 921600 bit/s,
então o resto do app trata os dados do mesmo jeito.
*/
class Esp32UsbClient {
  static const velocidade = 921600;

  UsbPort? _porta;
  int? _idDispositivo;
  StreamSubscription<UsbEvent>? _eventos;
  final _desconexoes = StreamController<bool>.broadcast();

  /// Nome do aparelho conectado, para mostrar na tela.
  String? nome;

  static bool get suportado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get conectado => _porta != null;

  /// Emite false quando o cabo é desconectado.
  Stream<bool> get conexao => _desconexoes.stream;

  Future<List<UsbDevice>> dispositivos() => UsbSerial.listDevices();

  /*
  Abre a porta serial. O Android pede permissão de USB na primeira vez. DTR e
  RTS ficam desligados porque, nas placas ESP32, eles reiniciam a placa ou a
  colocam em modo de gravação de firmware.
  */
  Future<Stream<Uint8List>> conectar(UsbDevice dispositivo) async {
    final porta = await dispositivo.create();
    if (porta == null) {
      throw StateError('Não foi possível acessar o ESP32 pelo cabo USB.');
    }
    if (!await porta.open()) {
      throw StateError(
        'O acesso ao USB foi negado ou o cabo foi desconectado. Tente de novo '
        'e toque em Permitir.',
      );
    }
    await porta.setDTR(false);
    await porta.setRTS(false);
    await porta.setPortParameters(
      velocidade,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );
    _porta = porta;
    _idDispositivo = dispositivo.deviceId;
    nome = dispositivo.productName ?? dispositivo.manufacturerName ?? 'ESP32';
    _eventos = UsbSerial.usbEventStream?.listen((evento) {
      if (evento.event == UsbEvent.ACTION_USB_DETACHED &&
          evento.device?.deviceId == _idDispositivo) {
        _desconexoes.add(false);
      }
    });
    final entrada = porta.inputStream;
    if (entrada == null) {
      await desconectar();
      throw StateError('A porta USB do ESP32 não enviou dados.');
    }
    return entrada;
  }

  Future<void> enviarComando(String comando) async {
    final porta = _porta;
    if (porta == null) {
      throw StateError('Conecte o ESP32 antes de enviar um comando.');
    }
    await porta.write(Uint8List.fromList(utf8.encode('$comando\n')));
  }

  Future<void> desconectar() async {
    await _eventos?.cancel();
    _eventos = null;
    final porta = _porta;
    _porta = null;
    _idDispositivo = null;
    nome = null;
    try {
      await porta?.close();
    } catch (_) {}
  }
}
