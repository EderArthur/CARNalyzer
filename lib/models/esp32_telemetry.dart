class Esp32Telemetry {
  static const signalNames = {
    'speedKmh',
    'rpm',
    'odometerKm',
    'coolantTempC',
    'batteryVoltage',
  };

  /// Only these values may be displayed or persisted as actual measurements.
  final Set<String> availableSignals;
  final double speedKmh;
  final double rpm;
  final double odometerKm;
  final double coolantTempC;
  final double batteryVoltage;

  const Esp32Telemetry({
    required this.speedKmh,
    required this.rpm,
    required this.odometerKm,
    required this.coolantTempC,
    required this.batteryVoltage,
    this.availableSignals = signalNames,
  });

  bool hasSignal(String name) => availableSignals.contains(name);
  bool get isComplete => signalNames.every(hasSignal);

  factory Esp32Telemetry.partial(Map<String, double> values) {
    final valid = {
      for (final entry in values.entries)
        if (signalNames.contains(entry.key) && entry.value.isFinite)
          entry.key: entry.value,
    };
    return Esp32Telemetry(
      speedKmh: valid['speedKmh'] ?? 0,
      rpm: valid['rpm'] ?? 0,
      odometerKm: valid['odometerKm'] ?? 0,
      coolantTempC: valid['coolantTempC'] ?? 0,
      batteryVoltage: valid['batteryVoltage'] ?? 0,
      availableSignals: Set.unmodifiable(valid.keys),
    );
  }

  factory Esp32Telemetry.fromJson(Map<String, dynamic> json) {
    return Esp32Telemetry(
      speedKmh: _readNumber(json, 'speedKmh'),
      rpm: _readNumber(json, 'rpm'),
      odometerKm: _readNumber(json, 'odometerKm'),
      coolantTempC: _readNumber(json, 'coolantTempC'),
      batteryVoltage: _readNumber(json, 'batteryVoltage'),
    );
  }

  static double _readNumber(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Campo de telemetria inválido ou ausente: $key');
  }
}
