class Esp32Telemetry {
  static const signalNames = {
    'speedKmh',
    'rpm',
    'odometerKm',
    'coolantTempC',
    'batteryVoltage',
  };

  /// Sinais opcionais usados pelos painéis. Só aparecem quando a fonte manda.
  static const optionalSignalNames = {
    'fuelPercent',
    'chargePercent',
    'oilPressureBar',
    'boostBar',
    'gear',
    'tripKm',
    'rangeKm',
    'avgEconomyKmL',
    'avgEnergyKwh100Km',
  };

  /// Luzes do painel reconhecidas no campo `lights`, com os nomes aceitos.
  static const lightAliases = {
    'leftTurn': ['leftTurn', 'esquerda'],
    'rightTurn': ['rightTurn', 'direita'],
    'positionLights': ['positionLights', 'posicao'],
    'lowBeam': ['lowBeam', 'baixo'],
    'highBeam': ['highBeam', 'alto'],
    'charging': ['charging', 'bateria'],
    'oilPressure': ['oilPressure', 'oleo'],
    'brake': ['brake', 'freio'],
    'airbag': ['airbag'],
    'checkEngine': ['checkEngine', 'injecao'],
  };

  /// Only these values may be displayed or persisted as actual measurements.
  final Set<String> availableSignals;
  final double speedKmh;
  final double rpm;
  final double odometerKm;
  final double coolantTempC;
  final double batteryVoltage;

  final double? fuelPercent;
  final double? chargePercent;
  final double? oilPressureBar;
  final double? boostBar;
  final String? gear;
  final double? tripKm;
  final double? rangeKm;
  final double? avgEconomyKmL;
  final double? avgEnergyKwh100Km;
  final String? clusterMessage;

  /// Estado das luzes. Uma chave ausente quer dizer estado desconhecido.
  final Map<String, bool> lights;

  const Esp32Telemetry({
    required this.speedKmh,
    required this.rpm,
    required this.odometerKm,
    required this.coolantTempC,
    required this.batteryVoltage,
    this.availableSignals = signalNames,
    this.fuelPercent,
    this.chargePercent,
    this.oilPressureBar,
    this.boostBar,
    this.gear,
    this.tripKm,
    this.rangeKm,
    this.avgEconomyKmL,
    this.avgEnergyKwh100Km,
    this.clusterMessage,
    this.lights = const {},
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
    /*
    Campos opcionais: aceita a unidade do painel ou a unidade que a rede
    do carro costuma usar, e converte.
    */
    double? opcional(String key) {
      final value = json[key];
      return value is num && value.isFinite ? value.toDouble() : null;
    }

    final consumoL100 = opcional('avgConsumptionL100Km');
    final turboMbar = opcional('boostMbar');
    final extras = <String, Object?>{
      'fuelPercent': opcional('fuelPercent'),
      'chargePercent': opcional('chargePercent'),
      'oilPressureBar': opcional('oilPressureBar'),
      'boostBar':
          opcional('boostBar') ?? (turboMbar == null ? null : turboMbar / 1000),
      'gear': switch (json['gear']) {
        final String g when g.trim().isNotEmpty => g.trim(),
        final int g when g > 0 => '$g',
        0 => 'N',
        _ => null,
      },
      'tripKm': opcional('tripKm'),
      'rangeKm': opcional('rangeKm'),
      'avgEconomyKmL':
          opcional('avgEconomyKmL') ??
          (consumoL100 == null || consumoL100 <= 0 ? null : 100 / consumoL100),
      'avgEnergyKwh100Km': opcional('avgEnergyKwh100Km'),
    };
    final mensagem = json['clusterMessage'];
    final luzesJson = json['lights'];
    final luzes = <String, bool>{
      if (luzesJson is Map)
        for (final MapEntry(key: luz, value: nomes) in lightAliases.entries)
          if (nomes.map((nome) => luzesJson[nome]).whereType<bool>().firstOrNull
              case final bool acesa)
            luz: acesa,
    };
    return Esp32Telemetry(
      speedKmh: _readNumber(json, 'speedKmh'),
      rpm: _readNumber(json, 'rpm'),
      odometerKm: _readNumber(json, 'odometerKm'),
      coolantTempC: _readNumber(json, 'coolantTempC'),
      batteryVoltage: _readNumber(json, 'batteryVoltage'),
      availableSignals: Set.unmodifiable({
        ...signalNames,
        for (final MapEntry(:key, :value) in extras.entries)
          if (value != null) key,
      }),
      fuelPercent: extras['fuelPercent'] as double?,
      chargePercent: extras['chargePercent'] as double?,
      oilPressureBar: extras['oilPressureBar'] as double?,
      boostBar: extras['boostBar'] as double?,
      gear: extras['gear'] as String?,
      tripKm: extras['tripKm'] as double?,
      rangeKm: extras['rangeKm'] as double?,
      avgEconomyKmL: extras['avgEconomyKmL'] as double?,
      avgEnergyKwh100Km: extras['avgEnergyKwh100Km'] as double?,
      clusterMessage: mensagem is String && mensagem.trim().isNotEmpty
          ? mensagem.trim()
          : null,
      lights: Map.unmodifiable(luzes),
    );
  }

  static double _readNumber(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Campo de telemetria inválido ou ausente: $key');
  }
}
