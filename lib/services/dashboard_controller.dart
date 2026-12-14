import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/dashboard_config.dart';
import '../models/dbc_catalog.dart';
import '../models/esp32_telemetry.dart';
import '../models/frame_can.dart';

class DashboardReading {
  final double? value;
  final String unit;
  final String? label;
  final DateTime at;
  final bool simulation;
  const DashboardReading({
    required this.value,
    required this.unit,
    required this.at,
    required this.simulation,
    this.label,
  });
  bool fresh(DateTime now) =>
      !now.difference(at).isNegative &&
      now.difference(at) <= const Duration(seconds: 5);
}

class DashboardController extends ChangeNotifier {
  static const assetPath = 'assets/dbc/vehicle.catalog.json';
  static const maxCards = 12;
  static const plotPalette = [
    0xFF58A6FF,
    0xFFFFA657,
    0xFF4ADE80,
    0xFFFDE047,
    0xFFC084FC,
    0xFFFB7185,
    0xFF22D3EE,
    0xFFF5F5F5,
  ];
  static const commonBindings = {
    'metric:speedKmh': '909:0:VITESSE_VEHICULE_ROUES',
    'metric:rpm': '520:0:REGIME_MOTEUR',
    'metric:odometerKm': '1362:0:KILOMETRAGE',
    'metric:coolantTempC': '1160:0:TEMP_EAU_MOT',
    'metric:batteryVoltage': '1293:0:TENSION_BATTERIE_UCFREIN',
  };
  static const commonUnits = {
    'metric:speedKmh': 'km/h',
    'metric:rpm': 'RPM',
    'metric:odometerKm': 'km',
    'metric:coolantTempC': '°C',
    'metric:batteryVoltage': 'V',
  };

  final String? savedConfig;
  final Future<void> Function(String)? onSave;
  DbcCatalog? catalog;
  DashboardMode mode = DashboardMode.common;
  bool expertGraph = false;

  /// No modo Simples, mostra o painel de instrumentos em vez dos cartões.
  bool simplesComPainel = true;
  List<String> plotSignals = ['909:0:VITESSE_VEHICULE_ROUES'];
  final Map<String, int> plotColors = {
    '909:0:VITESSE_VEHICULE_ROUES': 0xFF58A6FF,
  };
  final DateTime liveOrigin = DateTime.now().toUtc();
  List<DashboardCardConfig> _common = [...commonDashboardDefaults];
  List<DashboardCardConfig> _expert = [...expertDashboardDefaults];
  final Map<String, DashboardReading> _readings = {};
  final Map<String, ({FrameCan frame, bool simulation})> _pendingFrames = {};
  final Map<String, List<({DateTime at, double value})>> _history = {};
  Timer? _notification;
  Timer? _expiry;
  bool _disposed = false;
  String? loadError;
  String? saveError;
  Future<void> _saves = Future.value();

  DashboardController({this.savedConfig, this.onSave});

  List<DashboardCardConfig> get cards =>
      List.unmodifiable(mode == DashboardMode.common ? _common : _expert);
  Set<String> get selectedSignalKeys => {
    ...commonBindings.values,
    ...plotSignals,
    for (final card in _expert) card.signalKey,
  };

  Future<void> initialize({Future<String> Function()? load}) async {
    try {
      final text = await (load?.call() ?? rootBundle.loadString(assetPath));
      if (_disposed) return;
      catalog = DbcCatalog.fromJson(text);
      loadError = null;
      if (savedConfig != null) {
        try {
          final config = jsonDecode(savedConfig!) as Map<String, dynamic>;
          if (config['version'] != 1) {
            throw const FormatException('Versão inválida.');
          }
          mode = DashboardMode.values.byName(config['mode'] as String);
          expertGraph = config['expertGraph'] == true;
          simplesComPainel = config['simplesComPainel'] != false;
          if (config['plotSignals'] is List) {
            plotSignals = (config['plotSignals'] as List)
                .whereType<String>()
                .where((key) => catalog!.signals[key]?.supported == true)
                .toSet()
                .take(8)
                .toList();
          }
          if (config['plotColors'] is Map) {
            for (final entry in (config['plotColors'] as Map).entries) {
              if (entry.key is String && entry.value is int) {
                plotColors[entry.key as String] = entry.value as int;
              }
            }
          }
          List<DashboardCardConfig> restore(String key) {
            final result = (config[key] as List)
                .take(maxCards)
                .map(
                  (entry) => DashboardCardConfig.fromJson(
                    entry as Map<String, dynamic>,
                  ),
                )
                .toList();
            final ids = <String>{};
            return result
                .where(
                  (card) =>
                      ids.add(card.id) &&
                      (key == 'common'
                          ? commonUnits.containsKey(card.signalKey)
                          : catalog!.signals[card.signalKey]?.supported ==
                                true),
                )
                .toList();
          }

          _common = restore('common');
          _expert = config['expert'] == null
              ? [...expertDashboardDefaults]
              : restore('expert');
        } catch (_) {
          mode = DashboardMode.common;
          _common = [...commonDashboardDefaults];
          _expert = [...expertDashboardDefaults];
          saveError =
              'A configuração anterior era inválida; o painel padrão foi restaurado.';
        }
      }
      _expiry?.cancel();
      final pending = _pendingFrames.values.toList();
      _pendingFrames.clear();
      for (final item in pending) {
        ingestFrame(item.frame, simulation: item.simulation);
      }
      _expiry = Timer.periodic(const Duration(seconds: 1), (_) {
        final now = DateTime.now().toUtc();
        final expired = _readings.keys
            .where((key) => !_readings[key]!.fresh(now))
            .toList();
        if (expired.isNotEmpty) {
          for (final key in expired) {
            _readings.remove(key);
          }
          _scheduleNotify();
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Falha ao carregar catálogo DBC: $error\n$stackTrace');
      if (!_disposed) {
        loadError = 'Não foi possível carregar o DBC incorporado.';
      }
    }
    if (!_disposed) notifyListeners();
  }

  String get serialized => jsonEncode({
    'version': 1,
    'expertGraph': expertGraph,
    'simplesComPainel': simplesComPainel,
    'plotSignals': plotSignals,
    'plotColors': plotColors,
    'mode': mode.name,
    'common': _common.map((card) => card.toJson()).toList(),
    'expert': _expert.map((card) => card.toJson()).toList(),
  });

  void _changed() {
    notifyListeners();
    final snapshot = serialized;
    _saves = _saves.then((_) async {
      try {
        await onSave?.call(snapshot);
        if (!_disposed && saveError != null) {
          saveError = null;
          notifyListeners();
        }
      } catch (_) {
        if (!_disposed) {
          saveError = 'Não foi possível salvar a configuração do painel.';
          notifyListeners();
        }
      }
    });
  }

  Future<void> get saved => _saves;

  void setMode(DashboardMode value) {
    mode = value;
    _changed();
  }

  void setExpertGraph(bool value) {
    expertGraph = value;
    _changed();
  }

  void setSimplesComPainel(bool value) {
    simplesComPainel = value;
    _changed();
  }

  void addPlotSignal(String key) {
    if (catalog?.signals[key]?.supported != true || plotSignals.contains(key)) {
      return;
    }
    if (plotSignals.length >= 8) {
      throw const FormatException('Compare até 8 sinais por gráfico.');
    }
    final used = plotSignals.map((key) => plotColors[key]).toSet();
    plotColors.putIfAbsent(
      key,
      () => plotPalette.firstWhere(
        (color) => !used.contains(color),
        orElse: () => plotPalette[plotSignals.length % plotPalette.length],
      ),
    );
    plotSignals.add(key);
    _changed();
  }

  void removePlotSignal(String key) {
    plotSignals.remove(key);
    _pruneHistory();
    _changed();
  }

  void setPlotColor(String key, int color) {
    plotColors[key] = color;
    _changed();
  }

  void putCard(DashboardCardConfig card) {
    // Validate persisted and UI-generated configurations using the same rules.
    DashboardCardConfig.fromJson(card.toJson());
    if (mode == DashboardMode.common &&
        !commonUnits.containsKey(card.signalKey)) {
      throw const FormatException('Indicador comum desconhecido.');
    }
    if (mode == DashboardMode.expert &&
        catalog?.signals[card.signalKey]?.supported != true) {
      throw const FormatException('Sinal DBC indisponível.');
    }
    final target = mode == DashboardMode.common ? _common : _expert;
    final index = target.indexWhere((entry) => entry.id == card.id);
    if (index >= 0) {
      target[index] = card;
    } else if (target.length < maxCards) {
      target.add(card);
    } else {
      throw const FormatException('Limite de 12 cartões atingido.');
    }
    _changed();
  }

  void removeCard(String id) {
    (mode == DashboardMode.common ? _common : _expert).removeWhere(
      (card) => card.id == id,
    );
    _pruneHistory();
    _changed();
  }

  void moveCard(String id, int direction) {
    final target = mode == DashboardMode.common ? _common : _expert;
    final index = target.indexWhere((card) => card.id == id);
    final next = index + direction;
    if (index < 0 || next < 0 || next >= target.length) return;
    final card = target.removeAt(index);
    target.insert(next, card);
    _changed();
  }

  void restoreDefaults() {
    if (mode == DashboardMode.common) {
      _common = [...commonDashboardDefaults];
    } else {
      _expert = [...expertDashboardDefaults];
    }
    _pruneHistory();
    _changed();
  }

  void _pruneHistory() {
    final keys = {
      ...commonUnits.keys,
      ...plotSignals,
      for (final card in _expert) card.signalKey,
    };
    _history.removeWhere((key, _) => !keys.contains(key));
    _readings.removeWhere((key, _) => !keys.contains(key));
  }

  DashboardReading? reading(String key, {DateTime? at}) {
    final result = _readings[key];
    return result?.fresh(at ?? DateTime.now().toUtc()) == true ? result : null;
  }

  List<({DateTime at, double value})> history(String key) =>
      List.unmodifiable(_history[key] ?? []);

  String unit(String key) =>
      commonUnits[key] ?? catalog?.signals[key]?.unit ?? '';

  void _record(String key, DashboardReading reading) {
    _readings[key] = reading;
    final points = _history.putIfAbsent(key, () => []);
    if (reading.value == null) {
      points.clear();
      return;
    }
    if (points.isEmpty ||
        reading.at.difference(points.last.at) >=
            const Duration(milliseconds: 500)) {
      points.add((at: reading.at, value: reading.value!));
      if (points.length > 120) points.removeAt(0);
    }
  }

  void ingestFrame(FrameCan frame, {required bool simulation}) {
    if (catalog == null) {
      _pendingFrames['${frame.canId}:${frame.extended}'] = (
        frame: frame,
        simulation: simulation,
      );
      if (_pendingFrames.length > 256) {
        _pendingFrames.remove(_pendingFrames.keys.first);
      }
      return;
    }
    final decoded =
        catalog?.decode(frame, selectedSignalKeys) ??
        const <String, DbcValue>{};
    for (final entry in decoded.entries) {
      final signal = catalog!.signals[entry.key]!;
      final value = DashboardReading(
        value: entry.value.value,
        unit: signal.unit,
        label: entry.value.label,
        at: frame.capturedAt,
        simulation: simulation,
      );
      _record(entry.key, value);
      // Complete simulated JSON has priority over its synthetic wheel-speed frame.
      if (!simulation) {
        for (final binding in commonBindings.entries) {
          if (binding.value == entry.key) _record(binding.key, value);
        }
      }
    }
    if (decoded.isNotEmpty) _scheduleNotify();
  }

  void ingestTelemetry(Esp32Telemetry telemetry, {required bool simulation}) {
    final now = DateTime.now().toUtc();
    final values = {
      'speedKmh': telemetry.speedKmh,
      'rpm': telemetry.rpm,
      'odometerKm': telemetry.odometerKm,
      'coolantTempC': telemetry.coolantTempC,
      'batteryVoltage': telemetry.batteryVoltage,
    };
    for (final entry in values.entries) {
      if (telemetry.hasSignal(entry.key)) {
        final key = 'metric:${entry.key}';
        _record(
          key,
          DashboardReading(
            value: entry.value,
            unit: unit(key),
            at: now,
            simulation: simulation,
          ),
        );
      }
    }
    if (simulation && catalog != null) {
      final wave = (math.sin(now.millisecondsSinceEpoch / 10000) + 1) / 2;
      for (final card in [
        ..._expert,
        for (final key in plotSignals)
          DashboardCardConfig(
            id: 'plot:$key',
            signalKey: key,
            title: key,
            display: DashboardDisplay.chart,
          ),
      ]) {
        final signal = catalog!.signals[card.signalKey];
        if (signal == null) continue;
        final binding = commonBindings.entries
            .where((entry) => entry.value == card.signalKey)
            .firstOrNull;
        final known = binding == null ? null : _readings[binding.key];
        if (known != null && known.value != null) {
          _record(
            card.signalKey,
            DashboardReading(
              value: known.value,
              unit: signal.unit,
              at: now,
              simulation: true,
            ),
          );
          continue;
        }
        final choices = signal.choices.entries
            .where((choice) => !signal.invalidValues.contains(choice.key))
            .toList();
        final minimum = signal.minimum ?? card.minimum;
        final maximum = signal.maximum ?? card.maximum;
        double value = minimum + wave * (maximum - minimum);
        String? label;
        if (choices.isNotEmpty) {
          final choice = choices[(wave * (choices.length - 1)).round()];
          value = double.parse(choice.key) * signal.scale + signal.offset;
          label = choice.value;
        }
        _record(
          card.signalKey,
          DashboardReading(
            value: value,
            unit: signal.unit,
            label: label,
            at: now,
            simulation: true,
          ),
        );
      }
    }
    _scheduleNotify();
  }

  void clearReadings() {
    _pendingFrames.clear();
    _readings.clear();
    _history.clear();
    _scheduleNotify();
  }

  void _scheduleNotify() {
    if (_disposed) return;
    _notification ??= Timer(const Duration(milliseconds: 100), () {
      _notification = null;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    _notification?.cancel();
    super.dispose();
  }
}
