import 'dart:convert';

import 'esp32_telemetry.dart';

/// Gravidade de um alerta de telemetria.
enum NivelAlerta { atencao, critico }

/// Alerta ativo gerado quando um sinal sai da faixa configurada.
class AlertaTelemetria {
  final String sinal;
  final String mensagem;
  final NivelAlerta nivel;

  const AlertaTelemetria({
    required this.sinal,
    required this.mensagem,
    required this.nivel,
  });
}

/// Limites configuráveis para os alertas de telemetria.
class LimitesAlerta {
  final bool ativo;
  final double temperaturaAguaMax;
  final double bateriaMin;
  final double bateriaMax;
  final double rpmMax;
  final double velocidadeMax;

  const LimitesAlerta({
    this.ativo = true,
    this.temperaturaAguaMax = 105,
    this.bateriaMin = 11.8,
    this.bateriaMax = 15.0,
    this.rpmMax = 6000,
    this.velocidadeMax = 120,
  });

  LimitesAlerta copyWith({
    bool? ativo,
    double? temperaturaAguaMax,
    double? bateriaMin,
    double? bateriaMax,
    double? rpmMax,
    double? velocidadeMax,
  }) => LimitesAlerta(
    ativo: ativo ?? this.ativo,
    temperaturaAguaMax: temperaturaAguaMax ?? this.temperaturaAguaMax,
    bateriaMin: bateriaMin ?? this.bateriaMin,
    bateriaMax: bateriaMax ?? this.bateriaMax,
    rpmMax: rpmMax ?? this.rpmMax,
    velocidadeMax: velocidadeMax ?? this.velocidadeMax,
  );

  Map<String, Object> toJson() => {
    'ativo': ativo,
    'temperaturaAguaMax': temperaturaAguaMax,
    'bateriaMin': bateriaMin,
    'bateriaMax': bateriaMax,
    'rpmMax': rpmMax,
    'velocidadeMax': velocidadeMax,
  };

  String encode() => jsonEncode(toJson());

  /// Lê os limites salvos; valores ausentes ou inválidos usam o padrão.
  factory LimitesAlerta.decode(String? raw) {
    const padrao = LimitesAlerta();
    if (raw == null) return padrao;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return padrao;
      double numero(String key, double fallback) {
        final value = json[key];
        return value is num && value.isFinite ? value.toDouble() : fallback;
      }

      final ativo = json['ativo'];
      return LimitesAlerta(
        ativo: ativo is bool ? ativo : padrao.ativo,
        temperaturaAguaMax: numero(
          'temperaturaAguaMax',
          padrao.temperaturaAguaMax,
        ),
        bateriaMin: numero('bateriaMin', padrao.bateriaMin),
        bateriaMax: numero('bateriaMax', padrao.bateriaMax),
        rpmMax: numero('rpmMax', padrao.rpmMax),
        velocidadeMax: numero('velocidadeMax', padrao.velocidadeMax),
      );
    } on FormatException {
      return padrao;
    }
  }

  /// Compara a telemetria com os limites. Só avalia sinais recebidos.
  List<AlertaTelemetria> avaliar(Esp32Telemetry? telemetry) {
    if (!ativo || telemetry == null) return const [];
    final alertas = <AlertaTelemetria>[];
    String f(double v, int d) => v.toStringAsFixed(d).replaceAll('.', ',');
    // Mostra uma casa a mais quando o arredondamento igualaria valor e limite.
    String fv(double v, double limite, int d) =>
        f(v, d) == f(limite, d) ? f(v, d + 1) : f(v, d);

    if (telemetry.hasSignal('coolantTempC') &&
        telemetry.coolantTempC > temperaturaAguaMax) {
      alertas.add(
        AlertaTelemetria(
          sinal: 'coolantTempC',
          mensagem:
              'Temperatura da água ${fv(telemetry.coolantTempC, temperaturaAguaMax, 0)} °C '
              '(limite ${f(temperaturaAguaMax, 0)} °C)',
          nivel: NivelAlerta.critico,
        ),
      );
    }
    if (telemetry.hasSignal('batteryVoltage')) {
      final v = telemetry.batteryVoltage;
      if (v < bateriaMin) {
        alertas.add(
          AlertaTelemetria(
            sinal: 'batteryVoltage',
            mensagem:
                'Bateria baixa ${fv(v, bateriaMin, 1)} V (mínimo ${f(bateriaMin, 1)} V)',
            nivel: NivelAlerta.critico,
          ),
        );
      } else if (v > bateriaMax) {
        alertas.add(
          AlertaTelemetria(
            sinal: 'batteryVoltage',
            mensagem:
                'Tensão alta ${fv(v, bateriaMax, 1)} V (máximo ${f(bateriaMax, 1)} V)',
            nivel: NivelAlerta.atencao,
          ),
        );
      }
    }
    if (telemetry.hasSignal('rpm') && telemetry.rpm > rpmMax) {
      alertas.add(
        AlertaTelemetria(
          sinal: 'rpm',
          mensagem:
              'RPM ${fv(telemetry.rpm, rpmMax, 0)} (limite ${f(rpmMax, 0)})',
          nivel: NivelAlerta.atencao,
        ),
      );
    }
    if (telemetry.hasSignal('speedKmh') && telemetry.speedKmh > velocidadeMax) {
      alertas.add(
        AlertaTelemetria(
          sinal: 'speedKmh',
          mensagem:
              'Velocidade ${fv(telemetry.speedKmh, velocidadeMax, 0)} km/h '
              '(limite ${f(velocidadeMax, 0)} km/h)',
          nivel: NivelAlerta.atencao,
        ),
      );
    }
    return alertas;
  }
}
