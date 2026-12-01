import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Ciclo de condução determinístico. Usa o mesmo protocolo do ESP32.
class TelemetrySimulator {
  Timer? _timer;

  /// Intervalo entre amostras. Mais curto deixa o painel mais fluido.
  static const int _intervaloMs = 350;

  /// Duração do ciclo de velocidade (sobe e desce) em segundos.
  static const double _cicloS = 90;

  double _odometer = 14285;
  int _sample = 0;
  double _lastSpeed = 0;
  int _ultimoTsMs = 0;

  /// RPM realista com marchas: sobe dentro da marcha e cai ao trocar,
  /// sempre acompanhando a velocidade.
  static const List<double> _limitesMarcha = [25, 45, 70, 100, 135, 220];

  double _rpmPara(double velocidade) {
    if (velocidade < 1) return 850;
    var minimo = 0.0;
    for (final maximo in _limitesMarcha) {
      if (velocidade <= maximo) {
        final fracao = (velocidade - minimo) / (maximo - minimo);
        return 1300 + fracao * (4700 - 1300);
      }
      minimo = maximo;
    }
    return 4700;
  }

  Uint8List nextPacket() {
    final tempoS = _sample * _intervaloMs / 1000;
    final fase = (tempoS % _cicloS) / _cicloS;
    final velocidade = (120 * math.pow(math.sin(fase * math.pi), 2)).toDouble();
    _lastSpeed = velocidade;
    _odometer += velocidade / 3600 * (_intervaloMs / 1000);
    _ultimoTsMs = (tempoS * 1000).round();
    final payload = {
      'type': 'telemetry',
      'source': 'simulation',
      'speedKmh': velocidade,
      'rpm': _rpmPara(velocidade),
      'odometerKm': _odometer,
      'coolantTempC': 88 + 6 * math.sin(fase * math.pi),
      'batteryVoltage': 14.1 + 0.15 * math.sin(fase * 2 * math.pi),
      'timestampMs': _ultimoTsMs,
    };
    _sample++;
    return Uint8List.fromList(utf8.encode('${jsonEncode(payload)}\n'));
  }

  /// ABR_38D sintético para exercitar captura e decodificação de velocidade.
  /// Nunca é enviado a um barramento físico.
  Uint8List nextCanPacket() {
    final speedHex = (_lastSpeed * 100)
        .round()
        .toRadixString(16)
        .padLeft(4, '0');
    return Uint8List.fromList(
      utf8.encode(
        '${jsonEncode({'type': 'can_frame', 'source': 'simulation', 'timestampMs': _ultimoTsMs, 'id': 0x38D, 'extended': false, 'rtr': false, 'dlc': 8, 'data': '${speedHex}000000000400'.toUpperCase()})}\n',
      ),
    );
  }

  bool get running => _timer != null;

  /// Continua de onde parou (ou começa do zero após [stop]).
  void start(void Function(Uint8List) onPacket) {
    pause();
    onPacket(nextPacket());
    onPacket(nextCanPacket());
    _timer = Timer.periodic(const Duration(milliseconds: _intervaloMs), (_) {
      onPacket(nextPacket());
      onPacket(nextCanPacket());
    });
  }

  /// Interrompe o envio mantendo a posição do ciclo de condução.
  void pause() {
    _timer?.cancel();
    _timer = null;
  }

  /// Interrompe e volta o ciclo ao início.
  void stop() {
    pause();
    _odometer = 14285;
    _sample = 0;
    _lastSpeed = 0;
    _ultimoTsMs = 0;
  }
}
