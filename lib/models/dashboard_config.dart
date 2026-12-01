enum DashboardMode { common, expert }

enum DashboardDisplay { value, gauge, odometer, chart }

class DashboardCardConfig {
  final String id;
  final String signalKey;
  final String title;
  final DashboardDisplay display;
  final double minimum;
  final double maximum;
  final int decimals;

  const DashboardCardConfig({
    required this.id,
    required this.signalKey,
    required this.title,
    required this.display,
    this.minimum = 0,
    this.maximum = 100,
    this.decimals = 1,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'signalKey': signalKey,
    'title': title,
    'display': display.name,
    'minimum': minimum,
    'maximum': maximum,
    'decimals': decimals,
  };

  factory DashboardCardConfig.fromJson(Map<String, dynamic> json) {
    final card = DashboardCardConfig(
      id: json['id'] as String,
      signalKey: json['signalKey'] as String,
      title: json['title'] as String,
      display: DashboardDisplay.values.byName(json['display'] as String),
      minimum: (json['minimum'] as num).toDouble(),
      maximum: (json['maximum'] as num).toDouble(),
      decimals: json['decimals'] as int,
    );
    if (!card.minimum.isFinite ||
        !card.maximum.isFinite ||
        card.maximum <= card.minimum ||
        card.decimals < 0 ||
        card.decimals > 4 ||
        card.title.trim().isEmpty ||
        card.title.length > 60) {
      throw const FormatException('Configuração de cartão inválida.');
    }
    return card;
  }
}

const commonDashboardDefaults = [
  DashboardCardConfig(
    id: 'speed',
    signalKey: 'metric:speedKmh',
    title: 'VELOCIDADE',
    display: DashboardDisplay.gauge,
    maximum: 180,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'rpm',
    signalKey: 'metric:rpm',
    title: 'RPM MOTOR',
    display: DashboardDisplay.gauge,
    maximum: 8000,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'odometer',
    signalKey: 'metric:odometerKm',
    title: 'HODÔMETRO TOTAL',
    display: DashboardDisplay.odometer,
    maximum: 9999999,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'coolant',
    signalKey: 'metric:coolantTempC',
    title: 'TEMPERATURA ÁGUA',
    display: DashboardDisplay.value,
    minimum: -40,
    maximum: 150,
  ),
  DashboardCardConfig(
    id: 'battery',
    signalKey: 'metric:batteryVoltage',
    title: 'VOLTAGEM BATERIA',
    display: DashboardDisplay.value,
    maximum: 20,
  ),
];

/*
Cartões que o modo Expert já traz prontos, com sinais do DBC úteis para
acompanhar motor e condução. Dá para trocar, mover ou remover cada um.
*/
const expertDashboardDefaults = [
  DashboardCardConfig(
    id: 'expert-rpm',
    signalKey: '520:0:REGIME_MOTEUR',
    title: 'ROTAÇÃO DO MOTOR',
    display: DashboardDisplay.gauge,
    maximum: 8000,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-velocidade',
    signalKey: '909:0:VITESSE_VEHICULE_ROUES',
    title: 'VELOCIDADE (RODAS)',
    display: DashboardDisplay.gauge,
    maximum: 220,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-acelerador',
    signalKey: '744:0:POS_ACCEL_COND_GMP',
    title: 'PEDAL DO ACELERADOR',
    display: DashboardDisplay.chart,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-torque',
    signalKey: '520:0:COUPLE_REEL',
    title: 'TORQUE REAL',
    display: DashboardDisplay.chart,
    minimum: -100,
    maximum: 400,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-agua',
    signalKey: '1160:0:TEMP_EAU_MOT',
    title: 'TEMPERATURA DA ÁGUA',
    display: DashboardDisplay.value,
    minimum: -40,
    maximum: 150,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-oleo',
    signalKey: '1160:0:TEMP_HUILE_MOT',
    title: 'TEMPERATURA DO ÓLEO',
    display: DashboardDisplay.value,
    minimum: -40,
    maximum: 160,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-turbo',
    signalKey: '1128:0:PRESSION_SURAL',
    title: 'PRESSÃO DO TURBO',
    display: DashboardDisplay.value,
    maximum: 3000,
    decimals: 0,
  ),
  DashboardCardConfig(
    id: 'expert-bateria',
    signalKey: '1293:0:TENSION_BATTERIE_UCFREIN',
    title: 'TENSÃO DA BATERIA',
    display: DashboardDisplay.value,
    minimum: 7,
    maximum: 18.5,
  ),
];
