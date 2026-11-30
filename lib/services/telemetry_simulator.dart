import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Deterministic driving cycle. Uses the same wire protocol as the ESP32.
class TelemetrySimulator {
  Timer? _timer;
  double _odometer = 14285;
  int _sample = 0;
  double _lastSpeed = 0;

  Uint8List nextPacket() {
    final phase = (_sample % 120) / 120;
    final speed = 100 * math.pow(math.sin(phase * math.pi), 2);
    _lastSpeed = speed.toDouble();
    _odometer += speed / 3600;
    final payload = {
      'type': 'telemetry',
      'source': 'simulation',
      'speedKmh': speed,
      'rpm': 800 + speed * 32,
      'odometerKm': _odometer,
      'coolantTempC': 85 + 7 * math.sin(phase * math.pi),
      'batteryVoltage': 14.1 + 0.15 * math.sin(phase * 2 * math.pi),
      'timestampMs': _sample++ * 1000,
    };
    return Uint8List.fromList(utf8.encode('${jsonEncode(payload)}\n'));
  }

  /// Synthetic ABR_38D for exercising capture and wheel-speed decoding.
  /// Never sent onto a physical vehicle bus.
  Uint8List nextCanPacket() {
    final speedHex = (_lastSpeed * 100)
        .round()
        .toRadixString(16)
        .padLeft(4, '0');
    return Uint8List.fromList(
      utf8.encode(
        '${jsonEncode({'type': 'can_frame', 'source': 'simulation', 'timestampMs': (_sample - 1).clamp(0, _sample) * 1000, 'id': 0x38D, 'extended': false, 'rtr': false, 'dlc': 8, 'data': '${speedHex}000000000400'.toUpperCase()})}\n',
      ),
    );
  }

  bool get running => _timer != null;

  /// Continua de onde parou (ou começa do zero após [stop]).
  void start(void Function(Uint8List) onPacket) {
    pause();
    onPacket(nextPacket());
    onPacket(nextCanPacket());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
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
  }
}
