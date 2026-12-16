import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:usb_serial/usb_serial.dart';

import 'diagnostico_conexao.dart';

/// Chip USB da placa, reconhecido pelo fabricante (VID) e produto (PID).
class ChipUsb {
  final String nome;

  /// Driver do usb_serial usado quando a detecção automática falha.
  final String driver;

  /// USB nativo do ESP32-S3/C3: o DTR não reinicia a placa.
  final bool nativo;

  const ChipUsb(this.nome, this.driver, {this.nativo = false});

  static ChipUsb? identificar(int? vid, int? pid) {
    switch (vid) {
      case 0x10C4:
        return ChipUsb(pid == 0xEA60 ? 'CP2102' : 'CP210x', UsbSerial.CP210x);
      case 0x1A86:
        // CH9102 e CH343 seguem o padrão CDC; o CH340 tem driver próprio.
        if (pid == 0x55D4 || pid == 0x55D3) {
          return ChipUsb(pid == 0x55D4 ? 'CH9102' : 'CH343', UsbSerial.CDC);
        }
        return const ChipUsb('CH340', UsbSerial.CH34x);
      case 0x0403:
        return const ChipUsb('FTDI', UsbSerial.FTDI);
      case 0x067B:
        return const ChipUsb('PL2303', UsbSerial.PL2303);
      case 0x303A:
        return const ChipUsb(
          'USB nativo do ESP32',
          UsbSerial.CDC,
          nativo: true,
        );
    }
    return null;
  }
}

/*
Procura uma linha JSON válida nos bytes que chegam pela serial. Com a
velocidade errada chegam só bytes sem sentido, então achar uma linha que
começa com { e vira um objeto JSON confirma a velocidade.
*/
class DetectorJson {
  final _pendente = <int>[];
  int bytesRecebidos = 0;
  int linhasInvalidas = 0;

  static const _maximoLinha = 4096;

  bool adicionar(List<int> bytes) {
    bytesRecebidos += bytes.length;
    var achou = false;
    for (final b in bytes) {
      if (b == 0x0A) {
        if (_linhaValida(_pendente)) {
          achou = true;
        } else if (_pendente.isNotEmpty) {
          linhasInvalidas++;
        }
        _pendente.clear();
      } else if (_pendente.length < _maximoLinha) {
        _pendente.add(b);
      }
    }
    return achou;
  }

  void reiniciar() {
    _pendente.clear();
    bytesRecebidos = 0;
    linhasInvalidas = 0;
  }

  static bool _linhaValida(List<int> bytes) {
    try {
      final texto = utf8.decode(bytes).trim();
      if (!texto.startsWith('{')) return false;
      return jsonDecode(texto) is Map;
    } catch (_) {
      return false;
    }
  }
}

/*
Conexão com o ESP32 pelo cabo USB (Android com USB OTG). O firmware manda
pela serial as mesmas linhas JSON que manda pelo Bluetooth, então o resto
do app trata os dados do mesmo jeito. A velocidade é descoberta sozinha:
começa em 921600 e, se não chegar JSON válido, troca para 115200, e assim
por diante até achar.
*/
class Esp32UsbClient {
  static const velocidades = [921600, 115200];
  static const esperaPorVelocidade = Duration(seconds: 3);

  UsbPort? _porta;
  int? _idDispositivo;
  StreamSubscription<UsbEvent>? _eventos;
  StreamSubscription<Uint8List>? _entrada;
  StreamController<Uint8List>? _saida;
  Timer? _troca;
  final _desconexoes = StreamController<bool>.broadcast();
  final _diagnostico = DiagnosticoConexao.instancia;

  /// Nome do aparelho conectado, para mostrar na tela.
  String? nome;

  /// Velocidade em que chegou JSON válido, depois de detectada.
  int? velocidadeDetectada;

  static bool get suportado =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get conectado => _porta != null;

  /// Emite false quando o cabo é desconectado.
  Stream<bool> get conexao => _desconexoes.stream;

  /// Aparelhos USB ligados, com os chips conhecidos primeiro.
  Future<List<UsbDevice>> dispositivos() async {
    final lista = await UsbSerial.listDevices();
    lista.sort((a, b) {
      final ka = ChipUsb.identificar(a.vid, a.pid) == null ? 1 : 0;
      final kb = ChipUsb.identificar(b.vid, b.pid) == null ? 1 : 0;
      return ka.compareTo(kb);
    });
    return lista;
  }

  /// Nome para a lista de escolha, com o chip quando ele é conhecido.
  static String nomeDispositivo(UsbDevice d) {
    final base = d.productName ?? d.manufacturerName ?? 'Aparelho USB';
    final chip = ChipUsb.identificar(d.vid, d.pid);
    if (chip == null || base.contains(chip.nome)) return base;
    return '$base (${chip.nome})';
  }

  static String _hex(int? v) =>
      v == null ? '?' : v.toRadixString(16).toUpperCase().padLeft(4, '0');

  static String _driver(String tipo) => tipo.isEmpty ? 'automático' : tipo;

  /*
  Abre a porta serial. O Android pede permissão de USB na primeira vez.
  Primeiro deixa o plugin reconhecer o chip; se ele não reconhecer, força o
  driver certo pelo fabricante, e por último tenta o padrão CDC.
  */
  Future<UsbPort> _abrirPorta(UsbDevice dispositivo, ChipUsb? chip) async {
    final tentativas = <String>{
      '',
      if (chip != null) chip.driver,
      UsbSerial.CDC,
    };
    Object? ultimoErro;
    for (final tipo in tentativas) {
      try {
        final porta = await dispositivo.create(tipo);
        if (porta != null) {
          _diagnostico.usb('Driver ${_driver(tipo)} aceito.');
          return porta;
        }
        _diagnostico.usb('Driver ${_driver(tipo)} não reconheceu o chip.');
      } on PlatformException catch (erro) {
        ultimoErro = erro;
        final mensagem = erro.message ?? erro.code;
        _diagnostico.usb('Driver ${_driver(tipo)} falhou: $mensagem');
        if (mensagem.toLowerCase().contains('permission')) {
          throw StateError(
            'O acesso ao USB foi negado. Tente de novo e toque em Permitir.',
          );
        }
      }
    }
    debugPrint('Nenhum driver USB serviu: $ultimoErro');
    throw StateError(
      'O aparelho USB não foi reconhecido como uma porta serial. Confira se '
      'é o ESP32 e se o cabo transmite dados.',
    );
  }

  /*
  Conecta e devolve os dados da serial. Os dados só passam para o app
  depois que a velocidade certa é confirmada; antes disso seriam bytes sem
  sentido. [aoDetectar] é chamado com a velocidade encontrada.
  */
  Future<Stream<Uint8List>> conectar(
    UsbDevice dispositivo, {
    void Function(int velocidade)? aoDetectar,
  }) async {
    final chip = ChipUsb.identificar(dispositivo.vid, dispositivo.pid);
    _diagnostico.usb(
      'Conectando em ${nomeDispositivo(dispositivo)}, '
      'VID ${_hex(dispositivo.vid)} PID ${_hex(dispositivo.pid)}, '
      'chip ${chip?.nome ?? 'não identificado'}.',
    );
    final porta = await _abrirPorta(dispositivo, chip);
    if (!await porta.open()) {
      _diagnostico.usb('A porta não abriu (permissão negada ou cabo solto).');
      throw StateError(
        'O acesso ao USB foi negado ou o cabo foi desconectado. Tente de novo '
        'e toque em Permitir.',
      );
    }
    /*
    Nas placas com chip conversor, DTR e RTS reiniciam o ESP32 ou o colocam
    em modo de gravação, então ficam desligados. No USB nativo eles não
    reiniciam a placa, e alguns firmwares só mandam dados com o DTR ligado.
    */
    final dtr = chip?.nativo ?? false;
    await porta.setRTS(false);
    await porta.setDTR(dtr);
    _diagnostico.usb('Porta aberta, DTR ${dtr ? 'ligado' : 'desligado'}.');
    _porta = porta;
    _idDispositivo = dispositivo.deviceId;
    nome = nomeDispositivo(dispositivo);
    velocidadeDetectada = null;
    _eventos = UsbSerial.usbEventStream?.listen((evento) {
      if (evento.event == UsbEvent.ACTION_USB_DETACHED &&
          evento.device?.deviceId == _idDispositivo) {
        _diagnostico.usb('Cabo desconectado.');
        _desconexoes.add(false);
      }
    });
    final entrada = porta.inputStream;
    if (entrada == null) {
      _diagnostico.usb('A porta não ofereceu leitura.');
      await desconectar();
      throw StateError('A porta USB do ESP32 não enviou dados.');
    }

    final saida = StreamController<Uint8List>();
    _saida = saida;
    final detector = DetectorJson();
    var indice = 0;
    var trocas = 0;

    Future<void> aplicar(int velocidade) => porta.setPortParameters(
      velocidade,
      UsbPort.DATABITS_8,
      UsbPort.STOPBITS_1,
      UsbPort.PARITY_NONE,
    );

    void agendarTroca() {
      _troca?.cancel();
      _troca = Timer(esperaPorVelocidade, () async {
        if (_porta != porta || velocidadeDetectada != null) return;
        final atual = velocidades[indice];
        trocas++;
        // Depois das primeiras voltas, registra só de vez em quando.
        if (trocas <= 6 || trocas % 10 == 0) {
          _diagnostico.usb(
            'Sem JSON válido a $atual em ${esperaPorVelocidade.inSeconds} s '
            '(${detector.bytesRecebidos} bytes, '
            '${detector.linhasInvalidas} linhas inválidas).',
          );
        }
        indice = (indice + 1) % velocidades.length;
        detector.reiniciar();
        try {
          await aplicar(velocidades[indice]);
        } catch (erro) {
          _diagnostico.usb('Falha ao trocar a velocidade: $erro');
        }
        if (trocas <= 6) {
          _diagnostico.usb('Testando ${velocidades[indice]} bit/s.');
        }
        agendarTroca();
      });
    }

    await aplicar(velocidades[indice]);
    _diagnostico.usb('Testando ${velocidades[indice]} bit/s.');
    agendarTroca();

    _entrada = entrada.listen(
      (pedaco) {
        if (velocidadeDetectada == null) {
          if (!detector.adicionar(pedaco)) return;
          _troca?.cancel();
          final velocidade = velocidades[indice];
          velocidadeDetectada = velocidade;
          _diagnostico.usb('JSON válido recebido a $velocidade bit/s.');
          aoDetectar?.call(velocidade);
        }
        saida.add(pedaco);
      },
      onError: (Object erro, StackTrace pilha) {
        _diagnostico.usb('Erro na leitura: $erro');
        if (!saida.isClosed) saida.addError(erro, pilha);
      },
      onDone: () {
        if (!saida.isClosed) unawaited(saida.close());
      },
    );
    return saida.stream;
  }

  Future<void> enviarComando(String comando) async {
    final porta = _porta;
    if (porta == null) {
      throw StateError('Conecte o ESP32 antes de enviar um comando.');
    }
    await porta.write(Uint8List.fromList(utf8.encode('$comando\n')));
  }

  Future<void> desconectar() async {
    _troca?.cancel();
    _troca = null;
    await _eventos?.cancel();
    _eventos = null;
    await _entrada?.cancel();
    _entrada = null;
    final saida = _saida;
    _saida = null;
    if (saida != null && !saida.isClosed) unawaited(saida.close());
    final porta = _porta;
    _porta = null;
    _idDispositivo = null;
    nome = null;
    velocidadeDetectada = null;
    try {
      await porta?.close();
    } catch (_) {}
  }
}
