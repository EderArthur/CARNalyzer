import 'package:carnalyzer/models/esp32_telemetry.dart';
import 'package:carnalyzer/models/limites_alerta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Esp32Telemetry telemetria(Map<String, double> values) =>
      Esp32Telemetry.partial(values);

  test('no alerts inside the configured limits', () {
    const limites = LimitesAlerta();
    final t = telemetria({
      'speedKmh': 80.0,
      'rpm': 3000.0,
      'odometerKm': 1000.0,
      'coolantTempC': 90.0,
      'batteryVoltage': 14.1,
    });
    expect(limites.avaliar(t), isEmpty);
  });

  test('critical and warning alerts are raised above the limits', () {
    const limites = LimitesAlerta(velocidadeMax: 60);
    final t = telemetria({
      'speedKmh': 80.0,
      'rpm': 3000.0,
      'odometerKm': 1000.0,
      'coolantTempC': 110.0,
      'batteryVoltage': 11.2,
    });
    final alertas = limites.avaliar(t);
    expect(alertas.map((a) => a.sinal), [
      'coolantTempC',
      'batteryVoltage',
      'speedKmh',
    ]);
    expect(alertas.where((a) => a.nivel == NivelAlerta.critico), hasLength(2));
  });

  test('disabled alerts and missing signals produce nothing', () {
    final t = telemetria({'coolantTempC': 130.0});
    expect(const LimitesAlerta(ativo: false).avaliar(t), isEmpty);
    expect(const LimitesAlerta().avaliar(t).single.sinal, 'coolantTempC');
  });

  test('saved limits survive encode and decode', () {
    const limites = LimitesAlerta(rpmMax: 4500, bateriaMin: 12.2);
    final restored = LimitesAlerta.decode(limites.encode());
    expect(restored.rpmMax, 4500);
    expect(restored.bateriaMin, 12.2);
    expect(LimitesAlerta.decode('invalido').rpmMax, 6000);
  });
}
