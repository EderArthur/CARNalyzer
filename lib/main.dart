import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data/banco_dados_local.dart';
import 'data/local_preferences.dart';
import 'core/app_colors.dart';
import 'core/app_theme.dart';
export 'data/local_preferences.dart';
export 'core/app_colors.dart';
export 'core/app_theme.dart';
import 'services/file_export.dart';
import 'services/log_export.dart';
import 'services/log_report_pdf.dart';
import 'models/esp32_telemetry.dart';
import 'models/entrada_log.dart';
import 'models/frame_can.dart';
import 'models/frame_telemetria.dart';
import 'services/esp32_ble_client.dart';
import 'services/telemetry_simulator.dart';
import 'services/ble_line_decoder.dart';
import 'models/vehicle_network_profile.dart';
import 'services/can_telemetry_decoder.dart';
import 'services/live_frame_buffer.dart';
import 'presentation/live_frames_panel.dart';
import 'models/dashboard_config.dart';
import 'services/dashboard_controller.dart';
import 'services/log_analysis_controller.dart';
import 'presentation/log_import_panel.dart';

part 'presentation/vehicle_page.dart';
part 'presentation/telemetry_page.dart';
part 'presentation/logs_page.dart';
part 'presentation/about_page.dart';
part 'presentation/configurable_dashboard.dart';
part 'presentation/signal_graph_view.dart';
part 'presentation/shared_widgets.dart';

void main() {
  runApp(const AplicativoCARNalyzer());
}

class AplicativoCARNalyzer extends StatefulWidget {
  const AplicativoCARNalyzer({super.key});

  @override
  State<AplicativoCARNalyzer> createState() => _AplicativoCARNalyzerState();
}

class _AplicativoCARNalyzerState extends State<AplicativoCARNalyzer> {
  bool isDarkMode = true;
  bool _isLoadingPreferences = true;
  String? _initializationError;
  PersistenciaLocal? _persistencia;
  BancoDadosLocal? _bancoDados;
  List<EntradaLog> _logsIniciais = [];

  @override
  void dispose() {
    final database = _bancoDados;
    if (database != null) unawaited(database.fechar());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_carregarPreferencias());
  }

  Future<void> _carregarPreferencias() async {
    setState(() {
      _isLoadingPreferences = true;
      _initializationError = null;
    });
    BancoDadosLocal? database;
    try {
      final preferences = await SharedPreferences.getInstance();
      database = await BancoDadosLocal.abrir();
      const legacyLogsKey = 'carnalyzer.logs';
      final legacyLogs = preferences.getString(legacyLogsKey);
      await database.importarLogsLegados(legacyLogs);
      await database.marcarGravacoesInterrompidas();
      if (legacyLogs != null && !await preferences.remove(legacyLogsKey)) {
        throw const FormatException(
          'O histórico antigo não pôde ser removido.',
        );
      }
      final logs = await database.listarLogs();
      if (!mounted) {
        await database.fechar();
        return;
      }
      final persistence = PersistenciaLocal(preferences);
      setState(() {
        _persistencia = persistence;
        _bancoDados = database;
        _logsIniciais = logs;
        isDarkMode = persistence.temaEscuro;
        _isLoadingPreferences = false;
      });
    } on Exception catch (error, stackTrace) {
      debugPrint(
        'Não foi possível inicializar a persistência local: $error\n$stackTrace',
      );
      if (database != null) await database.fechar();
      if (!mounted) return;
      setState(() {
        _initializationError = error.toString();
        _isLoadingPreferences = false;
      });
    }
  }

  void _atualizarTema(bool value) {
    setState(() => isDarkMode = value);
    final persistence = _persistencia;
    if (persistence != null) {
      unawaited(persistence.salvarTema(value));
    }
  }

  ThemeData _buildTheme() => TemaAplicacao.construir(escuro: isDarkMode);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CARNalyzer',
      theme: _buildTheme(),
      darkTheme: _buildTheme(),
      themeAnimationDuration: const Duration(milliseconds: 250),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _isLoadingPreferences
          ? const TelaCarregamento()
          : _initializationError != null
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        size: 48,
                        color: CoresAplicacao.red,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Não foi possível abrir o banco de dados local.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_initializationError!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _carregarPreferencias,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ShellPrincipal(
              isDarkMode: isDarkMode,
              onThemeChanged: _atualizarTema,
              persistencia: _persistencia,
              bancoDados: _bancoDados!,
              logsIniciais: _logsIniciais,
              iniciarSimulacao: true,
            ),
    );
  }
}

class ShellPrincipal extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final PersistenciaLocal? persistencia;
  final BancoDadosLocal bancoDados;
  final List<EntradaLog> logsIniciais;
  final bool iniciarSimulacao;
  final VehicleNetworkProfile networkProfile;
  final Esp32BleClient? bleClient;

  const ShellPrincipal({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    this.persistencia,
    required this.bancoDados,
    required this.logsIniciais,
    this.iniciarSimulacao = false,
    this.networkProfile = const Sear2NetworkProfile(),
    this.bleClient,
  });

  @override
  State<ShellPrincipal> createState() => _ShellPrincipalState();
}

class _ShellPrincipalState extends State<ShellPrincipal> {
  int selected = 1;
  bool connected = false;
  bool _isConnecting = false;
  bool _disconnectRequested = false;
  bool _isFinalizingRecording = false;
  bool _isStartingRecording = false;
  bool isRecording = false;
  int recordingSeconds = 0;
  Timer? _recordingTimer;
  String brand = 'Fastback';
  String model = 'Impétus';
  String year = '2026';
  final List<EntradaLog> logs = [];
  late final Esp32BleClient _bleClient;
  late final DashboardController _dashboard;
  final LogAnalysisController _analysis = LogAnalysisController();
  final BleLineDecoder _lineDecoder = BleLineDecoder();
  final TelemetrySimulator _simulator = TelemetrySimulator();
  bool _simulationEnabled = false;
  final Stopwatch _recordingClock = Stopwatch();
  late final CanTelemetryDecoder _canDecoder;
  bool _deviceSimulation = false;
  Timer? _telemetryWatchdog;
  final Stopwatch _lastTelemetry = Stopwatch();
  final LiveFrameBuffer _liveFrames = LiveFrameBuffer();
  Timer? _canUiUpdate;
  Future<void> _frameSaveQueue = Future<void>.value();
  int? _activeLogId;
  EntradaLog? _activeLog;
  bool _frameSaveErrorShown = false;
  BleDevice? _connectedDevice;
  Esp32Telemetry? _telemetry;
  StreamSubscription<Uint8List>? _telemetrySubscription;
  StreamSubscription<bool>? _connectionSubscription;

  @override
  void initState() {
    super.initState();
    _bleClient = widget.bleClient ?? Esp32BleClient();
    _dashboard = DashboardController(
      savedConfig: widget.persistencia?.carregarDashboard(),
      onSave: widget.persistencia?.salvarDashboard,
    );
    unawaited(_dashboard.initialize());
    _canDecoder = CanTelemetryDecoder(widget.networkProfile);
    logs.addAll(widget.logsIniciais);
    if (widget.iniciarSimulacao) _alternarSimulacao();
    final persistence = widget.persistencia;
    if (persistence == null) return;

    final vehicle = persistence.carregarVeiculo();
    brand = vehicle.brand;
    model = vehicle.model;
    year = vehicle.year;
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> conectar() async {
    if (_isConnecting) return;
    if (_simulationEnabled) {
      if (isRecording || _isStartingRecording) {
        _mostrarErroBluetooth(
          'Finalize a gravação simulada antes de conectar o ESP32.',
        );
        return;
      }
      _alternarSimulacao();
    }
    if (connected) {
      await _disconnectEsp32();
      return;
    }

    final device = await showDialog<BleDevice>(
      context: context,
      builder: (context) => _DialogoDispositivosBle(client: _bleClient),
    );
    if (device == null || !mounted) return;

    setState(() => _isConnecting = true);
    try {
      await _bleClient.connect(device);
      if (!mounted) {
        await _bleClient.disconnect();
        return;
      }
      setState(() {
        connected = true;
        _deviceSimulation = false;
        _connectedDevice = device;
        _telemetry = null;
        _lineDecoder.reset();
        _canDecoder.reset();
        _dashboard.clearReadings();
      });
      _telemetrySubscription = _bleClient
          .telemetryStream(device.deviceId)
          .listen(_receberTelemetria, onError: _onErroTelemetria);
      _connectionSubscription = _bleClient
          .connectionChanges(device.deviceId)
          .listen(_onEstadoConexao, onError: _onErroTelemetria);
      _telemetryWatchdog = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted &&
            _telemetry != null &&
            _lastTelemetry.elapsed.inSeconds >= 5) {
          _canDecoder.reset();
          setState(() => _telemetry = null);
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Não foi possível conectar ao ESP32: $error\n$stackTrace');
      _mostrarErroBluetooth('Não foi possível conectar ao ESP32: $error');
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _disconnectEsp32() async {
    setState(() => _isConnecting = true);
    _disconnectRequested = true;
    try {
      await _bleClient.disconnect();
      _limparEstadoConexao();
    } catch (error, stackTrace) {
      debugPrint('Não foi possível desconectar do ESP32: $error\n$stackTrace');
      _mostrarErroBluetooth('Não foi possível desconectar do ESP32: $error');
    } finally {
      _disconnectRequested = false;
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _disconnectOnDispose() async {
    try {
      await _bleClient.disconnect();
    } catch (error, stackTrace) {
      debugPrint('Erro ao encerrar BLE durante dispose: $error\n$stackTrace');
    }
  }

  void _limparEstadoConexao() {
    unawaited(_telemetrySubscription?.cancel());
    unawaited(_connectionSubscription?.cancel());
    _telemetrySubscription = null;
    _connectionSubscription = null;
    _connectedDevice = null;
    _telemetryWatchdog?.cancel();
    _canUiUpdate?.cancel();
    _canUiUpdate = null;
    _canDecoder.reset();
    _dashboard.clearReadings();
    _lineDecoder.reset();
    if (mounted) {
      setState(() {
        connected = false;
        _deviceSimulation = false;
        _telemetry = null;
      });
    }
  }

  void _onEstadoConexao(bool isConnected) {
    if (!isConnected && mounted && connected && !_disconnectRequested) {
      _limparEstadoConexao();
      unawaited(_disconnectOnDispose());
      _mostrarErroBluetooth('A conexão Bluetooth com o ESP32 foi encerrada.');
    }
  }

  void _receberTelemetria(Uint8List chunk) {
    for (final line in _lineDecoder.add(chunk)) {
      _processarLinhaTelemetria(line);
    }
  }

  void _alternarSimulacao() {
    if (isRecording || _isStartingRecording || connected || _isConnecting) {
      return;
    }
    setState(() {
      _simulationEnabled = !_simulationEnabled;
      _deviceSimulation = false;
      _telemetry = null;
      _lineDecoder.reset();
      _canDecoder.reset();
      _dashboard.clearReadings();
    });
    if (_simulationEnabled) {
      _simulator.start(_receberTelemetria);
    } else {
      _simulator.stop();
    }
  }

  void _processarLinhaTelemetria(String line) {
    try {
      final decoded = jsonDecode(line);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('O pacote não é um objeto JSON.');
      }
      if (decoded['type'] == 'can_frame') {
        _processarFrameCan(decoded, line);
        return;
      }
      final telemetry = Esp32Telemetry.fromJson(decoded);
      _dashboard.ingestTelemetry(
        telemetry,
        simulation: _simulationEnabled || decoded['source'] == 'simulation',
      );
      if (isRecording && !_isFinalizingRecording) {
        _liveFrames.add(
          LiveFrame(
            receivedAt: DateTime.now().toUtc(),
            label: 'TELEMETRIA',
            payload: line,
            details: decoded['source'] == 'simulation'
                ? 'SIMULAÇÃO • JSON'
                : 'ESP32 • JSON',
          ),
        );
      }
      _lastTelemetry
        ..reset()
        ..start();
      if (mounted) {
        setState(() {
          _telemetry = telemetry;
          _deviceSimulation = decoded['source'] == 'simulation';
        });
      }
      final activeLog = _activeLog;
      if (_deviceSimulation &&
          isRecording &&
          !_isFinalizingRecording &&
          activeLog != null &&
          activeLog.sourceDevice != 'simulation') {
        final simulatedLog = activeLog.copyWith(
          sourceDevice: 'simulation',
          summary: 'SIMULAÇÃO • Gravação de dados fictícios em andamento',
        );
        _activeLog = simulatedLog;
        _frameSaveQueue = _frameSaveQueue.then((_) async {
          try {
            await widget.bancoDados.atualizarLog(simulatedLog);
          } on Exception catch (error, stackTrace) {
            _mostrarErroPersistencia(
              'identificar a sessão simulada',
              error,
              stackTrace,
            );
          }
        });
      }
      _salvarFrameDeTelemetria(telemetry, line);
    } on FormatException catch (error, stackTrace) {
      debugPrint('Pacote BLE de telemetria inválido: $error\n$stackTrace');
    }
  }

  void _processarFrameCan(Map<String, dynamic> json, String payload) {
    final logId = _activeLogId;
    final frame = FrameCan.fromJson(
      logId: logId ?? 0,
      capturedAt: DateTime.now().toUtc(),
      json: json,
      rawPayload: payload,
    );
    _dashboard.ingestFrame(
      frame,
      simulation:
          _simulationEnabled ||
          _deviceSimulation ||
          json['source'] == 'simulation',
    );
    final telemetry = _canDecoder.add(frame);
    if (telemetry != null &&
        mounted &&
        !_simulationEnabled &&
        !_deviceSimulation) {
      _dashboard.ingestTelemetry(telemetry, simulation: false);
      _lastTelemetry
        ..reset()
        ..start();
      _canUiUpdate ??= Timer(const Duration(milliseconds: 100), () {
        _canUiUpdate = null;
        if (mounted) {
          setState(
            () => _telemetry = _canDecoder.snapshot(DateTime.now().toUtc()),
          );
        }
      });
      if (telemetry.isComplete) _salvarFrameDeTelemetria(telemetry, payload);
    }
    if (!isRecording || _isFinalizingRecording || logId == null) return;
    _liveFrames.add(
      LiveFrame.can(
        frame,
        simulation:
            _simulationEnabled ||
            _deviceSimulation ||
            json['source'] == 'simulation',
        speed: telemetry?.hasSignal('speedKmh') == true
            ? telemetry!.speedKmh
            : null,
      ),
    );
    _frameSaveQueue = _frameSaveQueue.then((_) async {
      try {
        await widget.bancoDados.salvarFrameCan(frame);
      } on Exception catch (error, stackTrace) {
        debugPrint('Não foi possível salvar um frame CAN: $error\n$stackTrace');
        if (!_frameSaveErrorShown && mounted) {
          _frameSaveErrorShown = true;
          _mostrarErroBluetooth('Um frame CAN não pôde ser salvo: $error');
        }
      }
    });
  }

  void _salvarFrameDeTelemetria(Esp32Telemetry telemetry, String payload) {
    if (!telemetry.isComplete) return;
    final logId = _activeLogId;
    if (!isRecording || _isFinalizingRecording || logId == null) return;

    final frame = FrameTelemetria(
      logId: logId,
      capturedAt: DateTime.now().toUtc(),
      speedKmh: telemetry.speedKmh,
      rpm: telemetry.rpm,
      odometerKm: telemetry.odometerKm,
      coolantTempC: telemetry.coolantTempC,
      batteryVoltage: telemetry.batteryVoltage,
      rawPayload: payload,
    );

    _frameSaveQueue = _frameSaveQueue.then((_) async {
      try {
        await widget.bancoDados.salvarFrame(frame);
      } on Exception catch (error, stackTrace) {
        debugPrint('Não foi possível salvar um frame BLE: $error\n$stackTrace');
        if (!_frameSaveErrorShown && mounted) {
          _frameSaveErrorShown = true;
          _mostrarErroBluetooth(
            'Um frame recebido não pôde ser salvo no log: $error',
          );
        }
      }
    });
  }

  void _onErroTelemetria(Object error, StackTrace stackTrace) {
    debugPrint('Erro no fluxo BLE do ESP32: $error\n$stackTrace');
    _mostrarErroBluetooth('A conexão BLE apresentou um erro: $error');
  }

  void _mostrarErroBluetooth(String message) {
    if (!mounted) return;
    mostrarAviso(context, message, tipo: TipoAviso.erro);
  }

  void atualizarVeiculo(String nextBrand, String nextModel, String nextYear) {
    setState(() {
      brand = nextBrand;
      model = nextModel;
      year = nextYear;
    });
    final persistence = widget.persistencia;
    if (persistence != null) {
      unawaited(
        persistence.salvarVeiculo(
          VeiculoPersistido(brand: nextBrand, model: nextModel, year: nextYear),
        ),
      );
    }
  }

  Future<void> adicionarLog(EntradaLog log) async {
    try {
      final savedLog = await widget.bancoDados.criarLog(log);
      if (!mounted) return;
      setState(() => logs.insert(0, savedLog));
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('salvar o log', error, stackTrace);
    }
  }

  Future<void> atualizarLog(EntradaLog log) async {
    try {
      await widget.bancoDados.atualizarLog(log);
      if (!mounted) return;
      setState(() {
        final index = logs.indexWhere((existing) => existing.id == log.id);
        if (index >= 0) logs[index] = log;
      });
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('atualizar o log', error, stackTrace);
    }
  }

  Future<bool> excluirLog(EntradaLog log) async {
    final id = log.id;
    if (id == null) return false;
    try {
      await widget.bancoDados.excluirLog(id);
      if (!mounted) return true;
      setState(() => logs.removeWhere((entry) => entry.id == id));
      return true;
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('excluir o log', error, stackTrace);
      return false;
    }
  }

  void _mostrarErroPersistencia(
    String acao,
    Object error,
    StackTrace stackTrace,
  ) {
    debugPrint('Não foi possível $acao: $error\n$stackTrace');
    if (!mounted) return;
    mostrarAviso(
      context,
      'Não foi possível $acao: $error',
      tipo: TipoAviso.erro,
    );
  }

  void alternarGravacao() => unawaited(_alternarGravacao());

  Future<void> _alternarGravacao() async {
    if (_isStartingRecording) return;
    if (isRecording) {
      if (_isFinalizingRecording) return;
      final activeLog = _activeLog;
      final activeLogId = _activeLogId;
      if (activeLog == null || activeLogId == null) {
        _mostrarErroBluetooth('Não foi possível identificar a gravação ativa.');
        return;
      }
      _isFinalizingRecording = true;
      try {
        await _frameSaveQueue;
        final durationSeconds = _recordingClock.elapsed.inSeconds;
        final summary = activeLog.sourceDevice == 'simulation'
            ? 'SIMULAÇÃO • Dados fictícios do veículo'
            : connected
            ? 'Sessão gravada com telemetria BLE ativa'
            : 'Sessão gravada sem conexão BLE';
        await widget.bancoDados.finalizarLog(
          id: activeLogId,
          durationSeconds: durationSeconds,
          summary: summary,
        );
        final completedLog = activeLog.copyWith(
          durationSeconds: durationSeconds,
          summary: summary,
          status: EntradaLog.completedStatus,
        );
        _recordingClock.stop();
        _recordingTimer?.cancel();
        _recordingTimer = null;
        _activeLogId = null;
        _activeLog = null;
        _frameSaveErrorShown = false;
        if (mounted) {
          setState(() {
            isRecording = false;
            logs.insert(0, completedLog);
          });
        }
      } on Exception catch (error, stackTrace) {
        _mostrarErroPersistencia('finalizar a gravação', error, stackTrace);
      } finally {
        _isFinalizingRecording = false;
      }
      return;
    }

    if (!_simulationEnabled && !connected) {
      _mostrarErroBluetooth(
        'Conecte o ESP32 para iniciar uma gravação no modo normal.',
      );
      return;
    }
    final startedAt = DateTime.now();
    final log = EntradaLog(
      vehicle: '$brand $model $year',
      durationSeconds: 0,
      timestamp: startedAt
          .toLocal()
          .toString()
          .substring(0, 16)
          .replaceFirst('T', ' '),
      summary: _simulationEnabled || _deviceSimulation
          ? 'SIMULAÇÃO • Gravação de dados fictícios em andamento'
          : 'Gravação em andamento',
      status: EntradaLog.recordingStatus,
      sourceDevice: _simulationEnabled || _deviceSimulation
          ? 'simulation'
          : _connectedDevice?.name ?? _connectedDevice?.deviceId,
    );
    try {
      _isStartingRecording = true;
      final savedLog = await widget.bancoDados.iniciarLog(log);
      if (!mounted) return;
      if (!_simulationEnabled && !connected) {
        final interrupted = savedLog.copyWith(
          status: EntradaLog.interruptedStatus,
          summary: 'Conexão com o ESP32 perdida ao iniciar a gravação',
        );
        await widget.bancoDados.atualizarLog(interrupted);
        if (mounted) {
          setState(() => logs.insert(0, interrupted));
          _mostrarErroBluetooth('Conecte novamente o ESP32 para gravar.');
        }
        return;
      }
      _activeLog = savedLog;
      _activeLogId = savedLog.id;
      _frameSaveQueue = Future<void>.value();
      _frameSaveErrorShown = false;
      _liveFrames.clear();
      setState(() {
        isRecording = true;
        recordingSeconds = 0;
      });

      _recordingClock
        ..reset()
        ..start();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          _recordingClock.stop();
          _recordingTimer?.cancel();
          _recordingTimer = null;
          return;
        }

        setState(() {
          recordingSeconds = _recordingClock.elapsed.inSeconds;
        });
      });
    } on Exception catch (error, stackTrace) {
      _mostrarErroPersistencia('iniciar a gravação', error, stackTrace);
    } finally {
      _isStartingRecording = false;
    }
  }

  @override
  void dispose() {
    _simulator.stop();
    _dashboard.dispose();
    _analysis.dispose();
    _canUiUpdate?.cancel();
    _liveFrames.dispose();
    _telemetryWatchdog?.cancel();
    _recordingTimer?.cancel();
    unawaited(_telemetrySubscription?.cancel());
    unawaited(_connectionSubscription?.cancel());
    unawaited(_disconnectOnDispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      PaginaVeiculo(
        connected: connected,
        brand: brand,
        model: model,
        year: year,
        isDarkMode: widget.isDarkMode,
        isRecording: isRecording,
        onThemeChanged: widget.onThemeChanged,
        onConnect: () => unawaited(conectar()),
        isConnecting: _isConnecting,
        deviceName: _connectedDevice?.name,
        onVehicleChanged: atualizarVeiculo,
        onToggleRecording: alternarGravacao,
      ),
      PaginaTelemetria(
        connected: connected,
        brand: brand,
        model: model,
        year: year,
        isDarkMode: widget.isDarkMode,
        isRecording: isRecording,
        recordingSeconds: recordingSeconds,
        telemetry: _telemetry,
        dashboard: _dashboard,
        analysis: _analysis,
        onOpenLogs: () => setState(() => selected = 2),
        onLogRecorded: (log) => unawaited(adicionarLog(log)),
        onRecordingStateChanged: (recording, seconds) {
          setState(() {
            isRecording = recording;
            recordingSeconds = seconds;
          });
        },
        onToggleRecording: alternarGravacao,
      ),
      PaginaLogs(
        analysis: _analysis,
        onAnalyzeFile: () {
          _dashboard.setMode(DashboardMode.expert);
          _dashboard.setExpertGraph(true);
          setState(() => selected = 1);
        },
        logs: logs,
        onLoadFrames: widget.bancoDados.listarFrames,
        onLoadCanFrames: widget.bancoDados.listarFramesCan,
        onUpdateLog: atualizarLog,
        onDeleteLog: excluirLog,
        onExportDatabase: () async {
          final bytes = await widget.bancoDados.exportarBanco();
          return salvarArquivo(
            bytes,
            'carnalyzer.db',
            'application/vnd.sqlite3',
          );
        },
      ),
      const PaginaSobre(),
    ];

    final palette = PaletaApp.of(context);
    final statusText = _simulationEnabled || _deviceSimulation
        ? 'SIMULAÇÃO • Dados fictícios'
        : connected
        ? _telemetry == null || _telemetry!.availableSignals.isEmpty
              ? 'ESP32 • Aguardando telemetria válida'
              : 'ESP32 • Conexão real'
        : 'ESP32 • Desconectado';
    final statusColor = _simulationEnabled || _deviceSimulation
        ? CoresAplicacao.brandOrange
        : connected
        ? (_telemetry == null || _telemetry!.availableSignals.isEmpty
              ? CoresAplicacao.yellow
              : CoresAplicacao.green)
        : CoresAplicacao.red;
    final canToggleSimulation =
        !(isRecording || _isStartingRecording || connected || _isConnecting);

    final content = Column(
      children: [
        _FaixaStatus(
          icon: _simulationEnabled
              ? Icons.science_outlined
              : connected
              ? Icons.bluetooth_connected
              : Icons.bluetooth_disabled,
          text: statusText,
          color: statusColor,
          deviceName: connected ? _connectedDevice?.name : null,
          simulationEnabled: _simulationEnabled,
          onSimulationChanged: canToggleSimulation
              ? (_) => _alternarSimulacao()
              : null,
          simulationHint: canToggleSimulation
              ? null
              : isRecording
              ? 'Finalize a gravação para trocar a fonte'
              : 'Desconecte o ESP32 para simular',
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: isRecording
              ? _FaixaGravacao(
                  duration: _formatDuration(recordingSeconds),
                  lit: recordingSeconds.isEven,
                  isDarkMode: widget.isDarkMode,
                  onStop: alternarGravacao,
                  onOpenFrames: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      child: SizedBox(
                        height:
                            (MediaQuery.sizeOf(context).height -
                                MediaQuery.viewInsetsOf(context).bottom) *
                            0.8,
                        child: LiveFramesPanel(buffer: _liveFrames),
                      ),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        Expanded(
          child: IndexedStack(index: selected, children: pages),
        ),
      ],
    );

    const destinations = [
      (Icons.tune_outlined, Icons.tune, 'Veículo'),
      (Icons.monitor_heart_outlined, Icons.monitor_heart, 'Telemetria'),
      (Icons.list_alt_outlined, Icons.list_alt, 'Logs'),
      (Icons.info_outline, Icons.info, 'Sobre'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (wide) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: selected,
                    onDestinationSelected: (index) =>
                        setState(() => selected = index),
                    labelType: NavigationRailLabelType.all,
                    leading: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 16),
                      child: LogoCarnalyzer(size: 40, palette: palette),
                    ),
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2),
                          label: Text(d.$3),
                        ),
                    ],
                  ),
                  VerticalDivider(width: 1, color: palette.borda),
                  Expanded(child: content),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          body: SafeArea(child: content),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selected,
            onDestinationSelected: (index) => setState(() => selected = index),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final d in destinations)
                NavigationDestination(
                  icon: Icon(d.$1),
                  selectedIcon: Icon(d.$2),
                  label: d.$3,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _FaixaStatus extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final String? deviceName;
  final bool simulationEnabled;
  final ValueChanged<bool>? onSimulationChanged;
  final String? simulationHint;

  const _FaixaStatus({
    required this.icon,
    required this.text,
    required this.color,
    required this.deviceName,
    required this.simulationEnabled,
    required this.onSimulationChanged,
    required this.simulationHint,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        child: Row(
          children: [
            PontoStatus(color: color, glow: color == CoresAplicacao.green),
            const SizedBox(width: 8),
            Icon(icon, size: 16, color: palette.textoSuave),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.texto,
                ),
              ),
            ),
            Tooltip(
              message: simulationHint ?? 'Alternar telemetria simulada',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Simular',
                    style: TextStyle(fontSize: 12, color: palette.textoSuave),
                  ),
                  Semantics(
                    label: 'Simular dados do veículo',
                    child: Transform.scale(
                      scale: .8,
                      child: Switch.adaptive(
                        value: simulationEnabled,
                        onChanged: onSimulationChanged,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaixaGravacao extends StatelessWidget {
  final String duration;
  final bool lit;
  final bool isDarkMode;
  final VoidCallback onStop;
  final VoidCallback onOpenFrames;

  const _FaixaGravacao({
    required this.duration,
    required this.lit,
    required this.isDarkMode,
    required this.onStop,
    required this.onOpenFrames,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PaletaApp.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
      decoration: BoxDecoration(
        color: CoresAplicacao.red.withValues(alpha: isDarkMode ? .14 : .08),
        border: Border(
          bottom: BorderSide(
            color: CoresAplicacao.red.withValues(alpha: isDarkMode ? .5 : .35),
          ),
        ),
      ),
      child: Row(
        children: [
          PontoStatus(color: CoresAplicacao.red, lit: lit, glow: true),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'GRAVANDO • $duration',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.texto,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onOpenFrames,
            icon: const Icon(Icons.list_alt, size: 16),
            label: const Text('Frames ao vivo'),
          ),
          IconButton(
            tooltip: 'Parar gravação',
            onPressed: onStop,
            color: CoresAplicacao.red,
            icon: const Icon(Icons.stop_circle_outlined),
          ),
        ],
      ),
    );
  }
}

class _DialogoDispositivosBle extends StatefulWidget {
  final Esp32BleClient client;

  const _DialogoDispositivosBle({required this.client});

  @override
  State<_DialogoDispositivosBle> createState() =>
      _DialogoDispositivosBleState();
}

class _DialogoDispositivosBleState extends State<_DialogoDispositivosBle> {
  final List<BleDevice> _devices = [];
  StreamSubscription<BleDevice>? _scanSubscription;
  Timer? _scanTimer;
  bool _scanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scanSubscription = widget.client.scanResults.listen(
      (device) {
        if (!mounted) return;
        final index = _devices.indexWhere(
          (item) => item.deviceId == device.deviceId,
        );
        setState(() {
          if (index == -1) {
            _devices.add(device);
          } else {
            _devices[index] = device;
          }
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Erro ao buscar dispositivos BLE: $error\n$stackTrace');
        if (mounted) setState(() => _error = error.toString());
      },
    );
  }

  Future<void> _startScan() async {
    if (_scanning) return;
    setState(() {
      _scanning = true;
      _error = null;
      _devices.clear();
    });
    try {
      await widget.client.startScan();
      if (!kIsWeb && mounted) {
        _scanTimer = Timer(const Duration(seconds: 15), _stopScan);
      } else if (mounted) {
        setState(() => _scanning = false);
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Não foi possível buscar dispositivos BLE: $error\n$stackTrace',
      );
      if (mounted) {
        setState(() {
          _scanning = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    try {
      await widget.client.stopScan();
    } catch (error, stackTrace) {
      debugPrint('Não foi possível encerrar a busca BLE: $error\n$stackTrace');
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  bool _provavelEsp32(BleDevice device) {
    final name = (device.name ?? '').toUpperCase();
    return name.contains('CARN') || name.contains('ESP32');
  }

  Future<void> _selectDevice(BleDevice device) async {
    await _stopScan();
    if (mounted) Navigator.of(context).pop(device);
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    unawaited(_scanSubscription?.cancel());
    if (_scanning) unawaited(widget.client.stopScan());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.bluetooth_searching, color: colorScheme.primary),
      title: const Text('Conectar ao ESP32'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              kIsWeb
                  ? 'No navegador, escolha o ESP32 na janela de dispositivos Bluetooth.'
                  : 'Ligue o ESP32 e inicie a busca por dispositivos BLE próximos.',
            ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Falha na busca: $_error',
                  style: TextStyle(color: colorScheme.error),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_scanning && _devices.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    LinearProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Procurando dispositivos próximos...'),
                  ],
                ),
              )
            else if (_devices.isNotEmpty)
              SizedBox(
                height: 260,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _devices.length,
                  itemBuilder: (context, index) {
                    final devices = [..._devices]
                      ..sort((x, y) {
                        final px = _provavelEsp32(x) ? 0 : 1;
                        final py = _provavelEsp32(y) ? 0 : 1;
                        if (px != py) return px.compareTo(py);
                        return (y.rssi ?? -999).compareTo(x.rssi ?? -999);
                      });
                    final device = devices[index];
                    final likely = _provavelEsp32(device);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      color: likely
                          ? colorScheme.primary.withValues(alpha: .08)
                          : null,
                      child: ListTile(
                        leading: Icon(
                          likely ? Icons.developer_board : Icons.bluetooth,
                          color: likely ? colorScheme.primary : null,
                        ),
                        title: Text(
                          device.name?.isNotEmpty == true
                              ? device.name!
                              : 'Dispositivo BLE',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          device.deviceId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: _IndicadorSinal(rssi: device.rssi),
                        onTap: () => _selectDevice(device),
                      ),
                    );
                  },
                ),
              )
            else if (!_scanning)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Nenhum dispositivo encontrado ainda.'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (_scanning && !kIsWeb)
          TextButton(onPressed: _stopScan, child: const Text('Parar busca')),
        FilledButton.icon(
          onPressed: _scanning ? null : _startScan,
          icon: const Icon(Icons.search),
          label: Text(_scanning ? 'Buscando...' : 'Buscar dispositivos'),
        ),
      ],
    );
  }
}

class _IndicadorSinal extends StatelessWidget {
  final int? rssi;

  const _IndicadorSinal({required this.rssi});

  @override
  Widget build(BuildContext context) {
    final value = rssi;
    if (value == null) return const SizedBox.shrink();
    final bars = value >= -60
        ? 4
        : value >= -70
        ? 3
        : value >= -80
        ? 2
        : 1;
    final color = bars >= 3
        ? CoresAplicacao.green
        : bars == 2
        ? CoresAplicacao.yellow
        : CoresAplicacao.red;
    return Tooltip(
      message: '$value dBm',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: 4,
              height: 6.0 + i * 4,
              margin: const EdgeInsets.only(left: 2),
              decoration: BoxDecoration(
                color: i < bars ? color : color.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class CabecalhoPagina extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? badge;

  const CabecalhoPagina({
    super.key,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: PaletaApp.of(context).textoSuave,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Flexible(child: badge!),
        ],
      ],
    );
  }
}

class SeloStatus extends StatelessWidget {
  final String text;
  final Color color;

  const SeloStatus({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        border: Border.all(color: color.withValues(alpha: .55)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: .4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
