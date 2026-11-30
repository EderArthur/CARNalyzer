import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VeiculoPersistido {
  final String brand;
  final String model;
  final String year;

  const VeiculoPersistido({
    required this.brand,
    required this.model,
    required this.year,
  });
}

class PersistenciaLocal {
  static const _themeKey = 'carnalyzer.theme.dark';
  static const _vehicleKey = 'carnalyzer.vehicle';
  static const _dashboardKey = 'carnalyzer.dashboard.v1';

  final SharedPreferences _preferences;
  Future<void> _saveQueue = Future<void>.value();

  PersistenciaLocal(this._preferences);

  bool get temaEscuro => _preferences.getBool(_themeKey) ?? true;

  String? carregarDashboard() {
    final value = _preferences.get(_dashboardKey);
    return value is String ? value : null;
  }

  Future<void> salvarDashboard(String value) async {
    if (!await _preferences.setString(_dashboardKey, value)) {
      throw StateError('Não foi possível salvar o painel.');
    }
  }

  VeiculoPersistido carregarVeiculo() {
    final rawVehicle = _preferences.getString(_vehicleKey);
    if (rawVehicle == null) {
      return const VeiculoPersistido(
        brand: 'Fastback',
        model: 'Impétus',
        year: '2026',
      );
    }

    try {
      final decoded = jsonDecode(rawVehicle);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Formato de veículo inválido.');
      }
      final brand = decoded['brand'];
      final model = decoded['model'];
      final year = decoded['year'];
      if (brand is! String || model is! String || year is! String) {
        throw const FormatException('Formato de veículo inválido.');
      }
      return VeiculoPersistido(brand: brand, model: model, year: year);
    } on FormatException catch (error, stackTrace) {
      debugPrint(
        'Não foi possível carregar o veículo salvo: $error\n$stackTrace',
      );
      return const VeiculoPersistido(
        brand: 'Fastback',
        model: 'Impétus',
        year: '2026',
      );
    }
  }

  Future<void> salvarTema(bool isDarkMode) =>
      _enqueueSave('tema', () => _preferences.setBool(_themeKey, isDarkMode));

  Future<void> salvarVeiculo(VeiculoPersistido vehicle) => _enqueueSave(
    'veículo',
    () => _preferences.setString(
      _vehicleKey,
      jsonEncode({
        'brand': vehicle.brand,
        'model': vehicle.model,
        'year': vehicle.year,
      }),
    ),
  );

  Future<void> _enqueueSave(String item, Future<bool> Function() save) {
    _saveQueue = _saveQueue.then((_) async {
      try {
        if (!await save()) {
          debugPrint('Não foi possível salvar $item no armazenamento local.');
        }
      } on Exception catch (error, stackTrace) {
        debugPrint('Erro ao salvar $item: $error\n$stackTrace');
      }
    });
    return _saveQueue;
  }
}
