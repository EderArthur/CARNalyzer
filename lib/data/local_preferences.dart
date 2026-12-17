import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/limites_alerta.dart';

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
  static const _alertsKey = 'carnalyzer.alerts.v1';
  static const _devModeKey = 'carnalyzer.devmode';
  static const _estiloPainelKey = 'carnalyzer.painel.estilo';
  static const _termosKey = 'carnalyzer.termos.aceitos';
  static const _montadosKey = 'carnalyzer.painel.montados';
  static const _versaoAvisadaKey = 'carnalyzer.versao.avisada';
  static const _versaoAbertaKey = 'carnalyzer.versao.aberta';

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

  bool get modoDesenvolvedor => _preferences.getBool(_devModeKey) ?? false;

  Future<void> salvarModoDesenvolvedor(bool ativo) => _enqueueSave(
    'modo desenvolvedor',
    () => _preferences.setBool(_devModeKey, ativo),
  );

  /// Nome do estilo escolhido no Modo Painel. Nulo é o painel padrão.
  String? get estiloPainel => _preferences.getString(_estiloPainelKey);

  Future<void> salvarEstiloPainel(String? nome) => _enqueueSave(
    'estilo do painel',
    () => nome == null
        ? _preferences.remove(_estiloPainelKey)
        : _preferences.setString(_estiloPainelKey, nome),
  );

  /// Painéis montados no Modo Painel, em JSON.
  String? get paineisMontados => _preferences.getString(_montadosKey);

  Future<void> salvarPaineisMontados(String json) => _enqueueSave(
    'painéis montados',
    () => _preferences.setString(_montadosKey, json),
  );

  /// Última versão nova que já virou notificação, para não avisar de novo.
  String? get versaoAvisada => _preferences.getString(_versaoAvisadaKey);

  /// Relê do disco o que a verificação em segundo plano pode ter gravado.
  Future<void> recarregar() async {
    try {
      await _preferences.reload();
    } catch (_) {}
  }

  Future<void> salvarVersaoAvisada(String versao) => _enqueueSave(
    'versão avisada',
    () => _preferences.setString(_versaoAvisadaKey, versao),
  );

  /// Versão do app aberta por último, para mostrar as novidades depois de atualizar.
  String? get versaoAberta => _preferences.getString(_versaoAbertaKey);

  Future<void> salvarVersaoAberta(String versao) => _enqueueSave(
    'versão aberta',
    () => _preferences.setString(_versaoAbertaKey, versao),
  );

  /// Data da versão dos termos de uso que a pessoa aceitou por último.
  String? get termosAceitos => _preferences.getString(_termosKey);

  Future<void> salvarTermosAceitos(String dataTermos) => _enqueueSave(
    'aceite dos termos',
    () => _preferences.setString(_termosKey, dataTermos),
  );

  LimitesAlerta carregarLimites() =>
      LimitesAlerta.decode(_preferences.getString(_alertsKey));

  Future<void> salvarLimites(LimitesAlerta limites) => _enqueueSave(
    'limites de alerta',
    () => _preferences.setString(_alertsKey, limites.encode()),
  );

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
